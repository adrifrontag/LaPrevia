import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

/// Servicio nativo compartido para la cámara frontal/trasera integrada dentro de la app.
/// Mantiene un único [CameraController] activo para que el video no parpadee
/// al pasar del lobby al juego (por ejemplo, Cacho Alalay).
class NativeCameraService extends ChangeNotifier {
  NativeCameraService._();
  static final NativeCameraService instance = NativeCameraService._();

  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  bool _isBusy = false;
  bool _isEnabled = false;
  String? _error;

  CameraController? get controller => _controller;
  bool get isEnabled => _isEnabled;
  bool get isBusy => _isBusy;
  bool get isReady =>
      _isEnabled && _controller != null && _controller!.value.isInitialized;
  String? get error => _error;
  bool get canSwitchCamera => _cameras.length > 1;

  Future<bool> enable({bool preferFront = true}) async {
    if (_isBusy) return isReady;
    if (isReady) return true;

    _isBusy = true;
    _error = null;
    notifyListeners();

    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        _error = 'No se detectó cámara en este dispositivo.';
        _isEnabled = false;
        return false;
      }

      if (preferFront) {
        final frontIdx = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
        );
        _cameraIndex = frontIdx >= 0 ? frontIdx : 0;
      } else {
        _cameraIndex = _cameraIndex.clamp(0, _cameras.length - 1);
      }

      await _initController(_cameras[_cameraIndex]);
      _isEnabled = true;
      return true;
    } on CameraException catch (e) {
      _error = _friendlyError(e);
      _isEnabled = false;
      await _disposeController();
      return false;
    } catch (_) {
      _error = 'No se pudo iniciar la cámara. Revisa los permisos del dispositivo.';
      _isEnabled = false;
      await _disposeController();
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> disable() async {
    if (_isBusy) return;
    _isBusy = true;
    _isEnabled = false;
    _error = null;
    notifyListeners();

    try {
      await _disposeController();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> switchCamera() async {
    if (_cameras.length < 2 || _isBusy || !_isEnabled) return;
    _isBusy = true;
    _error = null;
    notifyListeners();

    try {
      _cameraIndex = (_cameraIndex + 1) % _cameras.length;
      await _disposeController();
      await _initController(_cameras[_cameraIndex]);
    } on CameraException catch (e) {
      _error = _friendlyError(e);
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> _initController(CameraDescription desc) async {
    final ctrl = CameraController(
      desc,
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await ctrl.initialize();
    _controller = ctrl;
  }

  Future<void> _disposeController() async {
    final prev = _controller;
    _controller = null;
    if (prev != null) {
      try {
        await prev.dispose();
      } catch (_) {}
    }
  }

  String _friendlyError(CameraException e) {
    final code = e.code.toLowerCase();
    if (code.contains('access') || code.contains('permission')) {
      return 'Permiso de cámara denegado. Actívalo en Ajustes del teléfono.';
    }
    if (code.contains('inuse') || code.contains('busy')) {
      return 'La cámara está siendo usada por otra aplicación.';
    }
    return 'No se pudo abrir la cámara (${e.code}).';
  }
}
