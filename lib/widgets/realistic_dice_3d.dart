import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/previa_theme.dart';

/// Dado con el diseño clásico de LaPrevia (esquinas limpias, sombra sólida
/// y bordes redondeados) combinado con física suave de lanzamiento y doble rebote.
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

    final remain = active ? math.pow(1.0 - t, 1.6).toDouble() : 0.0;
    final dirSign = math.cos(seed) >= 0 ? 1.0 : -1.0;

    final dx = active ? math.sin(t * math.pi * 1.5 + seed) * spreadX * remain : 0.0;
    final angle = active
        ? math.sin(t * math.pi * 4.2 + seed) * 0.55 * remain * dirSign
        : 0.0;
    final tiltX = active ? math.sin(t * math.pi * 3.0) * 0.28 * remain : 0.0;
    final scale = 1.0 + (lift / math.max(1.0, maxLift)) * 0.13;

    // Cambia de cara suavemente en el aire y fija el resultado final al caer
    final displayValue = (active && t < 0.78)
        ? ((value + (t * 14).floor() + seed.round()) % 6) + 1
        : value.clamp(1, 6);

    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.0018)
      ..rotateX(tiltX)
      ..rotateZ(angle);

    final dieBox = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: p.paperProp,
        borderRadius: BorderRadius.circular(size * 0.17),
        border: Border.all(
          color: borderColor ?? p.border,
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            offset: Offset(
              size * 0.042,
              size * 0.042 + (active ? lift * 0.08 : 0.0),
            ),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _Dice3DPipsPainter(
          value: displayValue,
          pipColor: p.propInk,
        ),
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
            child: Transform(
              alignment: Alignment.center,
              transform: transform,
              child: dieBox,
            ),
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
