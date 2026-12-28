import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/previa_theme.dart';

/// Dado 3D real con 6 caras ordenadas por profundidad (z-sorting),
/// sombreado por inclinación, física de lanzamiento, doble rebote y sombra en mesa.
class RealisticDice3D extends StatelessWidget {
  const RealisticDice3D({
    super.key,
    required this.value,
    required this.size,
    required this.progress,
    this.seed = 0.0,
    this.isRolling = false,
    this.borderColor,
    this.borderWidth = 2.4,
    this.liftOffset = 0.0,
    this.spreadX = 24.0,
    this.maxLift = 44.0,
    this.showTableShadow = true,
  });

  final int value;
  final double size;
  final double progress;
  final double seed;
  final bool isRolling;
  final Color? borderColor;
  final double borderWidth;
  final double liftOffset;
  final double spreadX;
  final double maxLift;
  final bool showTableShadow;

  /// Retorna la terna (top, bottom, right, left) consistente con un dado estándar
  /// donde caras opuestas suman 7, con `value` mirando al frente en reposo.
  static ({int front, int back, int right, int left, int top, int bottom})
      _adjacentFaces(int front) {
    switch (front) {
      case 1:
        return (front: 1, back: 6, right: 3, left: 4, top: 5, bottom: 2);
      case 2:
        return (front: 2, back: 5, right: 3, left: 4, top: 1, bottom: 6);
      case 3:
        return (front: 3, back: 4, right: 6, left: 1, top: 5, bottom: 2);
      case 4:
        return (front: 4, back: 3, right: 1, left: 6, top: 5, bottom: 2);
      case 5:
        return (front: 5, back: 2, right: 3, left: 4, top: 6, bottom: 1);
      case 6:
      default:
        return (front: 6, back: 1, right: 3, left: 4, top: 2, bottom: 5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final t = progress.clamp(0.0, 1.0);
    final active = isRolling && t < 0.999;

    // Física de lanzamiento y doble rebote realista
    double lift = 0.0;
    if (active) {
      if (t < 0.54) {
        final u = t / 0.54;
        lift = math.sin(u * math.pi) * maxLift;
      } else if (t < 0.80) {
        final u = (t - 0.54) / 0.26;
        lift = math.sin(u * math.pi) * (maxLift * 0.34);
      } else {
        final u = (t - 0.80) / 0.20;
        lift = math.sin(u * math.pi) * (maxLift * 0.11);
      }
    }

    // Desaceleración cúbica al aterrizar (termina exactamente en 0 rad)
    final remain = active ? math.pow(1.0 - t, 1.65).toDouble() : 0.0;
    final dirSign = math.cos(seed) >= 0 ? 1.0 : -1.0;

    // Varias vueltas reales en X/Y/Z que convergen suavemente a (0,0,0)
    final rx = active ? remain * (math.pi * 4.0 * dirSign + math.sin(seed) * 1.4) : 0.0;
    final ry = active ? remain * (math.pi * 3.0 * -dirSign + math.cos(seed) * 1.4) : 0.0;
    final rz = active ? math.sin(t * math.pi * 3.0 + seed) * 0.42 * remain : 0.0;
    final dx = active ? math.sin(t * math.pi * 1.4 + seed) * spreadX * remain : 0.0;
    final scale = 1.0 + (lift / math.max(1.0, maxLift)) * 0.14;

    final faces = _adjacentFaces(value.clamp(1, 6));
    final half = size / 2;

    // Construimos las 6 caras del cubo con su normal 3D para z-sorting
    final rotMatrix = Matrix4.identity()
      ..rotateX(rx)
      ..rotateY(ry)
      ..rotateZ(rz);

    final rawFaces = <({
      int faceValue,
      Matrix4 faceTransform,
      double nx,
      double ny,
      double nz,
    })>[
      (
        faceValue: faces.front,
        faceTransform: Matrix4.identity()..translateByDouble(0.0, 0.0, half, 1.0),
        nx: 0,
        ny: 0,
        nz: 1,
      ),
      (
        faceValue: faces.back,
        faceTransform: Matrix4.identity()
          ..rotateY(math.pi)
          ..translateByDouble(0.0, 0.0, half, 1.0),
        nx: 0,
        ny: 0,
        nz: -1,
      ),
      (
        faceValue: faces.right,
        faceTransform: Matrix4.identity()
          ..rotateY(math.pi / 2)
          ..translateByDouble(0.0, 0.0, half, 1.0),
        nx: 1,
        ny: 0,
        nz: 0,
      ),
      (
        faceValue: faces.left,
        faceTransform: Matrix4.identity()
          ..rotateY(-math.pi / 2)
          ..translateByDouble(0.0, 0.0, half, 1.0),
        nx: -1,
        ny: 0,
        nz: 0,
      ),
      (
        faceValue: faces.top,
        faceTransform: Matrix4.identity()
          ..rotateX(-math.pi / 2)
          ..translateByDouble(0.0, 0.0, half, 1.0),
        nx: 0,
        ny: -1,
        nz: 0,
      ),
      (
        faceValue: faces.bottom,
        faceTransform: Matrix4.identity()
          ..rotateX(math.pi / 2)
          ..translateByDouble(0.0, 0.0, half, 1.0),
        nx: 0,
        ny: 1,
        nz: 0,
      ),
    ];

    final m = rotMatrix.storage;
    final visibleFaces = <({
      int faceValue,
      Matrix4 fullTransform,
      double zDepth,
      double shade,
    })>[];

    for (final f in rawFaces) {
      // Normal transformada (nz > 0 significa mirando hacia el espectador)
      final nz = m[2] * f.nx + m[6] * f.ny + m[10] * f.nz;
      if (nz > -0.04) {
        final full = Matrix4.identity()
          ..setEntry(3, 2, 0.0020)
          ..multiply(rotMatrix)
          ..multiply(f.faceTransform);
        final shade = (1.0 - nz.clamp(0.0, 1.0)) * 0.22;
        visibleFaces.add((
          faceValue: f.faceValue,
          fullTransform: full,
          zDepth: nz,
          shade: shade,
        ));
      }
    }

    visibleFaces.sort((a, b) => a.zDepth.compareTo(b.zDepth));

    final cubeWidget = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final vf in visibleFaces)
            Transform(
              alignment: Alignment.center,
              transform: vf.fullTransform,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: Color.lerp(p.paperProp, p.shadow, vf.shade),
                  borderRadius: BorderRadius.circular(size * 0.17),
                  border: Border.all(
                    color: borderColor ?? p.border,
                    width: borderWidth,
                  ),
                ),
                child: CustomPaint(
                  painter: _Dice3DPipsPainter(
                    value: vf.faceValue,
                    pipColor: p.propInk,
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Transform.translate(
          offset: Offset(dx, -lift + liftOffset),
          child: Transform.scale(
            scale: scale,
            child: cubeWidget,
          ),
        ),
        if (showTableShadow) ...[
          SizedBox(height: size * 0.08),
          Container(
            width: (size * 0.84 - lift * 0.45).clamp(size * 0.45, size * 0.88),
            height: math.max(5.0, size * 0.075),
            decoration: BoxDecoration(
              color: p.shadow.withValues(
                alpha: (0.34 - (lift / math.max(1.0, maxLift)) * 0.18)
                    .clamp(0.10, 0.34),
              ),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ],
      ],
    );
  }
}

class _Dice3DPipsPainter extends CustomPainter {
  _Dice3DPipsPainter({required this.value, required this.pipColor});

  final int value;
  final Color pipColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = pipColor;
    final r = size.width * 0.095;
    final c = size.width * 0.5;
    final lo = size.width * 0.25;
    final hi = size.width * 0.75;

    final spots = <Offset>[];
    switch (value) {
      case 1:
        spots.add(Offset(c, c));
        break;
      case 2:
        spots.addAll([Offset(lo, lo), Offset(hi, hi)]);
        break;
      case 3:
        spots.addAll([Offset(lo, lo), Offset(c, c), Offset(hi, hi)]);
        break;
      case 4:
        spots.addAll([
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(lo, hi),
          Offset(hi, hi),
        ]);
        break;
      case 5:
        spots.addAll([
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(c, c),
          Offset(lo, hi),
          Offset(hi, hi),
        ]);
        break;
      case 6:
        spots.addAll([
          Offset(lo, lo),
          Offset(hi, lo),
          Offset(lo, c),
          Offset(hi, c),
          Offset(lo, hi),
          Offset(hi, hi),
        ]);
        break;
    }

    for (final s in spots) {
      canvas.drawCircle(s, r, paint);
    }
  }

  @override
  bool shouldRepaint(_Dice3DPipsPainter old) =>
      old.value != value || old.pipColor != pipColor;
}
