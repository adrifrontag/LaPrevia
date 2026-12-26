import 'dart:math' as math;
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

enum PreviaSfx {
  tap,
  diceShake,
  cupSlam,
  diceLand,
  cardSlide,
  wheelTick,
  wheelWin,
  turnBell,
  clockTick,
  buzzer,
}

class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final Map<PreviaSfx, Uint8List> _cache = {};
  final List<AudioPlayer> _pool = [];
  int _poolCursor = 0;
  bool _initialized = false;
  bool _throwToggle = false;

  bool soundEnabled = true;
  bool vibrationEnabled = true;

  void init() {
    if (_initialized) return;
    _initialized = true;
    try {
      for (int i = 0; i < 4; i++) {
        final player = AudioPlayer();
        player.setReleaseMode(ReleaseMode.stop);
        _pool.add(player);
      }
    } catch (_) {
      // Headless / test environment without platform audio channels.
    }
  }

  Future<void> play(PreviaSfx sfx) async {
    if (vibrationEnabled) {
      _hapticFor(sfx);
    }
    if (!soundEnabled) return;
    if (!_initialized) init();
    if (_pool.isEmpty) return;

    try {
      final player = _pool[_poolCursor % _pool.length];
      _poolCursor++;
      await player.stop();
      final assetPath = _assetFor(sfx);
      if (assetPath != null) {
        await player.play(AssetSource(assetPath), volume: _volumeFor(sfx));
      } else {
        final bytes = _cache.putIfAbsent(sfx, () => _synthesize(sfx));
        await player.play(BytesSource(bytes, mimeType: 'audio/wav'), volume: _volumeFor(sfx));
      }
    } catch (_) {
      // Safe fallback when audio hardware is unavailable.
    }
  }

  String? _assetFor(PreviaSfx sfx) {
    switch (sfx) {
      case PreviaSfx.diceShake:
        return 'sfx/dice_shake.wav';
      case PreviaSfx.cupSlam:
        return 'sfx/cup_slam.wav';
      case PreviaSfx.diceLand:
        _throwToggle = !_throwToggle;
        return _throwToggle ? 'sfx/dice_throw_1.wav' : 'sfx/dice_throw_2.wav';
      default:
        return null;
    }
  }

  void hapticLight() {
    if (vibrationEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void hapticMedium() {
    if (vibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  void hapticHeavy() {
    if (vibrationEnabled) {
      HapticFeedback.heavyImpact();
    }
  }

  void _hapticFor(PreviaSfx sfx) {
    switch (sfx) {
      case PreviaSfx.tap:
      case PreviaSfx.wheelTick:
      case PreviaSfx.clockTick:
        HapticFeedback.selectionClick();
        break;
      case PreviaSfx.cardSlide:
      case PreviaSfx.diceLand:
        HapticFeedback.lightImpact();
        break;
      case PreviaSfx.diceShake:
      case PreviaSfx.turnBell:
        HapticFeedback.mediumImpact();
        break;
      case PreviaSfx.cupSlam:
      case PreviaSfx.wheelWin:
      case PreviaSfx.buzzer:
        HapticFeedback.heavyImpact();
        break;
    }
  }

  double _volumeFor(PreviaSfx sfx) {
    switch (sfx) {
      case PreviaSfx.tap:
        return 0.22;
      case PreviaSfx.wheelTick:
        return 0.45;
      case PreviaSfx.clockTick:
        return 0.4;
      case PreviaSfx.cardSlide:
        return 0.55;
      case PreviaSfx.diceShake:
        return 0.85;
      case PreviaSfx.diceLand:
        return 0.90;
      case PreviaSfx.cupSlam:
        return 0.95;
      case PreviaSfx.turnBell:
      case PreviaSfx.wheelWin:
      case PreviaSfx.buzzer:
        return 0.7;
    }
  }

  Uint8List _synthesize(PreviaSfx sfx) {
    const int sampleRate = 22050;
    final rand = math.Random(42 + sfx.index);

    switch (sfx) {
      case PreviaSfx.tap:
        // Soft, warm wooden "pop" with smooth attack and no harsh overtones.
        return _buildWav(sampleRate, 0.068, (t, dur) {
          final attack = math.min(1.0, t / 0.006);
          final release = math.min(1.0, (dur - t) / 0.012);
          final env = attack * release * math.exp(-t * 44);
          final progress = t / dur;
          final freq = 420.0 - (130.0 * progress);
          final body = math.sin(2 * math.pi * freq * t) * 0.72 +
              math.sin(2 * math.pi * (freq * 1.5) * t) * 0.14;
          return body * env;
        });

      case PreviaSfx.wheelTick:
        return _buildWav(sampleRate, 0.032, (t, dur) {
          final env = math.exp(-t * 140);
          final noise = (rand.nextDouble() * 2 - 1) * 0.35;
          final click = math.sin(2 * math.pi * 1450 * t) * 0.65;
          return (click + noise) * env;
        });

      case PreviaSfx.clockTick:
        return _buildWav(sampleRate, 0.04, (t, dur) {
          final env = math.exp(-t * 110);
          return math.sin(2 * math.pi * 980 * t) * env * 0.6;
        });

      case PreviaSfx.cardSlide:
        return _buildWav(sampleRate, 0.14, (t, dur) {
          final env = math.sin(math.pi * (t / dur)) * math.exp(-t * 12);
          final paperNoise = (rand.nextDouble() * 2 - 1) * 0.75;
          final swoosh = math.sin(2 * math.pi * (240 + 480 * (t / dur)) * t) * 0.25;
          return (paperNoise + swoosh) * env;
        });

      case PreviaSfx.diceShake:
        // Dados chocando dentro de un cubilete de cuero (420 ms de agite real)
        return _buildWav(sampleRate, 0.42, (t, dur) {
          final strokes = [0.02, 0.09, 0.17, 0.24, 0.31, 0.37];
          double sample = 0.0;
          for (int i = 0; i < strokes.length; i++) {
            final dt = t - strokes[i];
            if (dt >= 0 && dt < 0.085) {
              // Golpe sordo contra el cuero + chasquido de dados de resina
              final leatherEnv = math.exp(-dt * 42);
              final clackEnv = math.exp(-dt * 95);
              final leatherThud = math.sin(2 * math.pi * (165 + i * 9) * dt) * 0.48 * leatherEnv;
              final diceClack =
                  (math.sin(2 * math.pi * (1450 + (i % 3) * 260) * dt) * 0.34 +
                      math.sin(2 * math.pi * 2420 * dt) * 0.18 +
                      (rand.nextDouble() * 2 - 1) * 0.42) *
                  clackEnv;
              sample += leatherThud + diceClack;
            }
          }
          // Leve roce continuo dentro del cubilete
          final rattle = (rand.nextDouble() * 2 - 1) * 0.06 * math.sin(math.pi * (t / dur));
          return (sample * 0.78 + rattle).clamp(-1.0, 1.0);
        });

      case PreviaSfx.cupSlam:
        // Golpe seco del cubilete de cuero contra la mesa de madera
        return _buildWav(sampleRate, 0.20, (t, dur) {
          final bodyEnv = math.exp(-t * 28);
          final impactEnv = math.exp(-t * 95);
          // Caída rápida de pitch típica de madera resonando
          final pitch = 135.0 - 55.0 * math.min(1.0, t / 0.06);
          final woodThump = math.sin(2 * math.pi * pitch * t) * 0.80 * bodyEnv;
          final leatherSlap =
              (math.sin(2 * math.pi * 320 * t) * 0.32 +
                  (rand.nextDouble() * 2 - 1) * 0.48) *
              impactEnv;
          return (woodThump + leatherSlap).clamp(-1.0, 1.0);
        });

      case PreviaSfx.diceLand:
        // Cascada de dados cayendo y rebotando sobre la mesa hasta asentarse
        return _buildWav(sampleRate, 0.38, (t, dur) {
          const hits = [0.00, 0.045, 0.095, 0.14, 0.195, 0.245, 0.30];
          const amps = [0.95, 0.82, 0.68, 0.52, 0.38, 0.24, 0.14];
          double sample = 0.0;
          for (int i = 0; i < hits.length; i++) {
            final dt = t - hits[i];
            if (dt >= 0 && dt < 0.075) {
              final env = math.exp(-dt * (65 + i * 10));
              final freq = 920.0 + (i % 3) * 240.0;
              final click = math.sin(2 * math.pi * freq * dt) * 0.52 +
                  math.sin(2 * math.pi * (freq * 2.1) * dt) * 0.24 +
                  math.sin(2 * math.pi * 240 * dt) * 0.30 +
                  (rand.nextDouble() * 2 - 1) * 0.28;
              sample += click * env * amps[i];
            }
          }
          return (sample * 0.72).clamp(-1.0, 1.0);
        });

      case PreviaSfx.turnBell:
        return _buildWav(sampleRate, 0.36, (t, dur) {
          final env = math.exp(-t * 7.5);
          return (math.sin(2 * math.pi * 880 * t) * 0.55 +
                  math.sin(2 * math.pi * 1318.5 * t) * 0.35 +
                  math.sin(2 * math.pi * 1760 * t) * 0.2) *
              env;
        });

      case PreviaSfx.wheelWin:
        return _buildWav(sampleRate, 0.45, (t, dur) {
          final double freq = t < 0.12
              ? 523.25
              : (t < 0.24 ? 659.25 : 783.99);
          final env = math.exp(-(t % 0.14) * 8) * (1 - t / dur * 0.4);
          return (math.sin(2 * math.pi * freq * t) * 0.6 +
                  math.sin(2 * math.pi * freq * 2 * t) * 0.2) *
              env;
        });

      case PreviaSfx.buzzer:
        return _buildWav(sampleRate, 0.42, (t, dur) {
          final env = (1 - t / dur) * 0.7;
          final raw = math.sin(2 * math.pi * 165 * t) +
              0.5 * math.sin(2 * math.pi * 330 * t) +
              0.3 * math.sin(2 * math.pi * 495 * t);
          return raw.clamp(-1.0, 1.0) * env * 0.6;
        });
    }
  }

  Uint8List _buildWav(
    int sampleRate,
    double durationSec,
    double Function(double t, double duration) sampler,
  ) {
    final int numSamples = (sampleRate * durationSec).round();
    final int dataSize = numSamples * 2;
    final byteData = ByteData(44 + dataSize);

    // RIFF header
    void writeAscii(int offset, String text) {
      for (int i = 0; i < text.length; i++) {
        byteData.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    byteData.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    byteData.setUint32(16, 16, Endian.little);
    byteData.setUint16(20, 1, Endian.little); // PCM
    byteData.setUint16(22, 1, Endian.little); // Mono
    byteData.setUint32(24, sampleRate, Endian.little);
    byteData.setUint32(28, sampleRate * 2, Endian.little);
    byteData.setUint16(32, 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    byteData.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final v = sampler(t, durationSec).clamp(-1.0, 1.0);
      byteData.setInt16(44 + i * 2, (v * 32767).round(), Endian.little);
    }

    return byteData.buffer.asUint8List();
  }
}
