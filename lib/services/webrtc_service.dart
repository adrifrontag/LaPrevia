import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Servicio WebRTC P2P con señalización por Supabase Realtime Broadcast.
/// Permite ver y escuchar en vivo a los demás jugadores dentro de la app
/// sin abrir apps externas.
class WebRtcRoomService extends ChangeNotifier {
  WebRtcRoomService._();
  static final WebRtcRoomService instance = WebRtcRoomService._();

  static const Map<String, dynamic> _rtcConfig = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
    'sdpSemantics': 'unified-plan',
  };

  String? _roomCode;
  String? _myId;
  RealtimeChannel? _channel;

  MediaStream? _localStream;
  RTCVideoRenderer? _localRenderer;
  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, RTCVideoRenderer> _remoteRenderers = {};
  final Map<String, List<RTCIceCandidate>> _pendingIce = {};

  bool _cameraEnabled = false;
  bool _micEnabled = false;
  bool _busy = false;
  String? _error;

  bool get isInRoom => _roomCode != null;
  bool get cameraEnabled => _cameraEnabled;
  bool get micEnabled => _micEnabled;
  bool get isBusy => _busy;
  String? get error => _error;
  RTCVideoRenderer? get localRenderer =>
      (_localRenderer != null && _localStream != null) ? _localRenderer : null;

  RTCVideoRenderer? remoteRendererFor(String peerId) => _remoteRenderers[peerId];

  Future<void> joinRoom({
    required String roomCode,
    required String myId,
  }) async {
    final upper = roomCode.toUpperCase();
    if (_roomCode == upper && _myId == myId) return;
    await leaveRoom();

    _roomCode = upper;
    _myId = myId;
    _error = null;

    if (!SupabaseService.instance.isReady) return;
    final client = Supabase.instance.client;

    final channel = client.channel('webrtc:$upper');
    _channel = channel;

    channel
        .onBroadcast(
          event: 'signal',
          callback: (payload) => _handleSignal(Map<String, dynamic>.from(payload)),
        )
        .subscribe((status, [err]) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            _sendSignal({'type': 'hello', 'from': _myId});
          }
        });
  }

  Future<void> leaveRoom() async {
    final prevCode = _roomCode;
    final prevId = _myId;
    if (prevCode != null && prevId != null && _channel != null) {
      _sendSignal({'type': 'bye', 'from': prevId});
    }

    _roomCode = null;
    _myId = null;

    final channel = _channel;
    _channel = null;
    if (channel != null && SupabaseService.instance.isReady) {
      try {
        await Supabase.instance.client.removeChannel(channel);
      } catch (_) {}
    }

    for (final pc in _peers.values) {
      try {
        await pc.close();
      } catch (_) {}
    }
    _peers.clear();
    _pendingIce.clear();

    for (final r in _remoteRenderers.values) {
      try {
        await r.dispose();
      } catch (_) {}
    }
    _remoteRenderers.clear();

    await _stopLocalStream();
    _cameraEnabled = false;
    _micEnabled = false;
    _error = null;
    notifyListeners();
  }

  Future<bool> toggleCamera() async {
    return setMedia(camera: !_cameraEnabled, mic: _micEnabled);
  }

  Future<bool> toggleMic() async {
    return setMedia(camera: _cameraEnabled, mic: !_micEnabled);
  }

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? [];
    if (tracks.isEmpty) return;
    try {
      await Helper.switchCamera(tracks.first);
    } catch (_) {}
  }

  Future<bool> setMedia({required bool camera, required bool mic}) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    notifyListeners();

    try {
      if (!camera && !mic) {
        await _stopLocalStream();
        _cameraEnabled = false;
        _micEnabled = false;
        _busy = false;
        notifyListeners();
        return true;
      }

      // If we don't have a local stream yet (or need video when only audio existed), capture media
      if (_localStream == null ||
          (camera && _localStream!.getVideoTracks().isEmpty)) {
        await _stopLocalStream();
        final stream = await navigator.mediaDevices.getUserMedia({
          'audio': {
            'echoCancellation': true,
            'noiseSuppression': true,
          },
          'video': camera
              ? {
                  'facingMode': 'user',
                  'width': {'ideal': 480},
                  'height': {'ideal': 640},
                  'frameRate': {'ideal': 20},
                }
              : false,
        });

        _localStream = stream;
        _localRenderer ??= RTCVideoRenderer();
        await _localRenderer!.initialize();
        _localRenderer!.srcObject = stream;

        // Attach tracks to existing peer connections & renegotiate
        for (final entry in _peers.entries) {
          final pc = entry.value;
          for (final track in stream.getTracks()) {
            await pc.addTrack(track, stream);
          }
          await _createAndSendOffer(entry.key, pc);
        }
      }

      for (final t in _localStream?.getVideoTracks() ?? const <MediaStreamTrack>[]) {
        t.enabled = camera;
      }
      for (final t in _localStream?.getAudioTracks() ?? const <MediaStreamTrack>[]) {
        t.enabled = mic;
      }

      _cameraEnabled = camera;
      _micEnabled = mic;
      _busy = false;
      notifyListeners();

      if (_roomCode != null && _myId != null) {
        _sendSignal({'type': 'hello', 'from': _myId});
      }
      return true;
    } catch (e) {
      _error = 'Permite el acceso a cámara y micrófono en Ajustes.';
      _busy = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _stopLocalStream() async {
    final stream = _localStream;
    _localStream = null;
    if (stream != null) {
      for (final t in stream.getTracks()) {
        try {
          await t.stop();
        } catch (_) {}
      }
      try {
        await stream.dispose();
      } catch (_) {}
    }
    if (_localRenderer != null) {
      _localRenderer!.srcObject = null;
    }
  }

  void _sendSignal(Map<String, dynamic> data) {
    final ch = _channel;
    if (ch == null) return;
    ch.sendBroadcastMessage(event: 'signal', payload: data);
  }

  Future<RTCPeerConnection> _getOrCreatePeer(String peerId) async {
    final existing = _peers[peerId];
    if (existing != null) return existing;

    final pc = await createPeerConnection(_rtcConfig);
    _peers[peerId] = pc;

    if (_localStream != null) {
      for (final track in _localStream!.getTracks()) {
        await pc.addTrack(track, _localStream!);
      }
    }

    pc.onIceCandidate = (candidate) {
      if (candidate.candidate == null) return;
      _sendSignal({
        'type': 'ice',
        'from': _myId,
        'to': peerId,
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
      });
    };

    pc.onTrack = (event) async {
      MediaStream? remoteStream;
      if (event.streams.isNotEmpty) {
        remoteStream = event.streams.first;
      } else {
        remoteStream = await createLocalMediaStream('remote_$peerId');
        await remoteStream.addTrack(event.track);
      }
      final renderer = _remoteRenderers[peerId] ?? RTCVideoRenderer();
      if (!_remoteRenderers.containsKey(peerId)) {
        await renderer.initialize();
        _remoteRenderers[peerId] = renderer;
      }
      renderer.srcObject = remoteStream;
      notifyListeners();
    };

    pc.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
        _removePeer(peerId);
      }
    };

    return pc;
  }

  Future<void> _removePeer(String peerId) async {
    final pc = _peers.remove(peerId);
    _pendingIce.remove(peerId);
    if (pc != null) {
      try {
        await pc.close();
      } catch (_) {}
    }
    final r = _remoteRenderers.remove(peerId);
    if (r != null) {
      try {
        await r.dispose();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _createAndSendOffer(String peerId, RTCPeerConnection pc) async {
    try {
      final offer = await pc.createOffer({
        'offerToReceiveAudio': 1,
        'offerToReceiveVideo': 1,
      });
      await pc.setLocalDescription(offer);
      _sendSignal({
        'type': 'offer',
        'from': _myId,
        'to': peerId,
        'sdp': offer.sdp,
        'sdpType': offer.type,
      });
    } catch (_) {}
  }

  Future<void> _handleSignal(Map<String, dynamic> msg) async {
    final from = msg['from']?.toString();
    final to = msg['to']?.toString();
    final type = msg['type']?.toString();
    if (from == null || from == _myId || type == null) return;
    if (to != null && to != _myId) return;

    if (type == 'bye') {
      await _removePeer(from);
      return;
    }

    if (type == 'hello') {
      final pc = await _getOrCreatePeer(from);
      if ((_myId ?? '').compareTo(from) < 0) {
        await _createAndSendOffer(from, pc);
      } else {
        // Reply hello so the initiator knows we are here too
        _sendSignal({'type': 'hello-ack', 'from': _myId, 'to': from});
      }
      return;
    }

    if (type == 'hello-ack') {
      final pc = await _getOrCreatePeer(from);
      if ((_myId ?? '').compareTo(from) < 0) {
        await _createAndSendOffer(from, pc);
      }
      return;
    }

    if (type == 'offer') {
      final pc = await _getOrCreatePeer(from);
      final sdp = msg['sdp']?.toString();
      final sdpType = msg['sdpType']?.toString() ?? 'offer';
      if (sdp == null) return;
      await pc.setRemoteDescription(RTCSessionDescription(sdp, sdpType));
      await _flushPendingIce(from, pc);
      final answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);
      _sendSignal({
        'type': 'answer',
        'from': _myId,
        'to': from,
        'sdp': answer.sdp,
        'sdpType': answer.type,
      });
      return;
    }

    if (type == 'answer') {
      final pc = _peers[from];
      if (pc == null) return;
      final sdp = msg['sdp']?.toString();
      final sdpType = msg['sdpType']?.toString() ?? 'answer';
      if (sdp == null) return;
      await pc.setRemoteDescription(RTCSessionDescription(sdp, sdpType));
      await _flushPendingIce(from, pc);
      return;
    }

    if (type == 'ice') {
      final candStr = msg['candidate']?.toString();
      final sdpMid = msg['sdpMid']?.toString();
      final mLine = (msg['sdpMLineIndex'] as num?)?.toInt();
      if (candStr == null) return;
      final candidate = RTCIceCandidate(candStr, sdpMid, mLine);
      final pc = _peers[from];
      if (pc == null) {
        (_pendingIce[from] ??= []).add(candidate);
      } else {
        try {
          await pc.addCandidate(candidate);
        } catch (_) {
          (_pendingIce[from] ??= []).add(candidate);
        }
      }
    }
  }

  Future<void> _flushPendingIce(String peerId, RTCPeerConnection pc) async {
    final list = _pendingIce.remove(peerId);
    if (list == null) return;
    for (final c in list) {
      try {
        await pc.addCandidate(c);
      } catch (_) {}
    }
  }
}
