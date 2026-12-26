import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/previa_theme.dart';

class AvatarCoaster extends StatelessWidget {
  const AvatarCoaster({
    super.key,
    required this.avatarId,
    this.size = 44,
    this.selected = false,
    this.backgroundColor,
    this.inkColor,
  });

  final AvatarId avatarId;
  final double size;
  final bool selected;
  final Color? backgroundColor;
  final Color? inkColor;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final bg = backgroundColor ?? (selected ? p.primary : p.paperProp);
    final ink = inkColor ?? p.propInk;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(
          color: selected ? p.border : ink,
          width: selected ? 2.8 : 2.2,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: p.shadow,
                  offset: const Offset(2, 2),
                ),
              ]
            : null,
      ),
      padding: EdgeInsets.all(size * 0.16),
      child: CustomPaint(
        painter: _AvatarGlyphPainter(avatarId: avatarId, ink: ink),
      ),
    );
  }
}

class _AvatarGlyphPainter extends CustomPainter {
  _AvatarGlyphPainter({required this.avatarId, required this.ink});
  final AvatarId avatarId;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = ink
      ..strokeWidth = math.max(1.8, size.width * 0.085)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = ink
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    switch (avatarId) {
      case AvatarId.dice:
        _drawIsoDie(canvas, w, h, stroke, fill);
        break;
      case AvatarId.mug:
        _drawBeerMug(canvas, w, h, stroke, fill);
        break;
      case AvatarId.spade:
        _drawSpadeCard(canvas, w, h, stroke, fill);
        break;
      case AvatarId.lemon:
        _drawLemonSlice(canvas, w, h, stroke, fill);
        break;
      case AvatarId.crown:
        _drawCrown(canvas, w, h, stroke, fill);
        break;
      case AvatarId.goblet:
        _drawGoblet(canvas, w, h, stroke, fill);
        break;
    }
  }

  void _drawIsoDie(Canvas canvas, double w, double h, Paint stroke, Paint fill) {
    final top = Path()
      ..moveTo(w * 0.5, h * 0.1)
      ..lineTo(w * 0.88, h * 0.3)
      ..lineTo(w * 0.5, h * 0.5)
      ..lineTo(w * 0.12, h * 0.3)
      ..close();
    final left = Path()
      ..moveTo(w * 0.12, h * 0.3)
      ..lineTo(w * 0.5, h * 0.5)
      ..lineTo(w * 0.5, h * 0.9)
      ..lineTo(w * 0.12, h * 0.7)
      ..close();
    final right = Path()
      ..moveTo(w * 0.88, h * 0.3)
      ..lineTo(w * 0.5, h * 0.5)
      ..lineTo(w * 0.5, h * 0.9)
      ..lineTo(w * 0.88, h * 0.7)
      ..close();

    canvas.drawPath(top, stroke);
    canvas.drawPath(left, stroke);
    canvas.drawPath(right, stroke);
    canvas.drawCircle(Offset(w * 0.5, h * 0.3), w * 0.055, fill);
    canvas.drawCircle(Offset(w * 0.25, h * 0.52), w * 0.05, fill);
    canvas.drawCircle(Offset(w * 0.37, h * 0.68), w * 0.05, fill);
    canvas.drawCircle(Offset(w * 0.69, h * 0.52), w * 0.05, fill);
    canvas.drawCircle(Offset(w * 0.69, h * 0.68), w * 0.05, fill);
  }

  void _drawBeerMug(Canvas canvas, double w, double h, Paint stroke, Paint fill) {
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.32, w * 0.48, h * 0.54),
      Radius.circular(w * 0.07),
    );
    canvas.drawRRect(body, stroke);

    final handle = Path()
      ..moveTo(w * 0.66, h * 0.42)
      ..lineTo(w * 0.84, h * 0.42)
      ..lineTo(w * 0.84, h * 0.72)
      ..lineTo(w * 0.66, h * 0.72);
    canvas.drawPath(handle, stroke);

    // Foam
    final foam = Path()
      ..moveTo(w * 0.17, h * 0.32)
      ..quadraticBezierTo(w * 0.24, h * 0.16, w * 0.38, h * 0.20)
      ..quadraticBezierTo(w * 0.48, h * 0.10, w * 0.60, h * 0.20)
      ..quadraticBezierTo(w * 0.70, h * 0.20, w * 0.67, h * 0.32);
    canvas.drawPath(foam, stroke);

    // Vertical lines
    canvas.drawLine(Offset(w * 0.33, h * 0.46), Offset(w * 0.33, h * 0.74), stroke);
    canvas.drawLine(Offset(w * 0.51, h * 0.46), Offset(w * 0.51, h * 0.74), stroke);
  }

  void _drawSpadeCard(Canvas canvas, double w, double h, Paint stroke, Paint fill) {
    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(-0.1);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.58, height: h * 0.76),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(rect, stroke);

    // Spade glyph inside
    final spade = Path()
      ..moveTo(0, -h * 0.16)
      ..cubicTo(w * 0.18, -h * 0.02, w * 0.18, h * 0.10, 0, h * 0.06)
      ..cubicTo(-w * 0.18, h * 0.10, -w * 0.18, -h * 0.02, 0, -h * 0.16)
      ..close();
    canvas.drawPath(spade, fill);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, h * 0.11), width: w * 0.07, height: h * 0.12),
      fill,
    );
    canvas.restore();
  }

  void _drawLemonSlice(Canvas canvas, double w, double h, Paint stroke, Paint fill) {
    final center = Offset(w * 0.5, h * 0.5);
    final r = w * 0.38;
    canvas.drawCircle(center, r, stroke);
    canvas.drawCircle(center, r * 0.78, stroke);
    for (int i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      canvas.drawLine(
        center,
        Offset(
          center.dx + math.cos(angle) * r * 0.76,
          center.dy + math.sin(angle) * r * 0.76,
        ),
        stroke,
      );
    }
  }

  void _drawCrown(Canvas canvas, double w, double h, Paint stroke, Paint fill) {
    final path = Path()
      ..moveTo(w * 0.12, h * 0.74)
      ..lineTo(w * 0.10, h * 0.34)
      ..lineTo(w * 0.32, h * 0.52)
      ..lineTo(w * 0.50, h * 0.24)
      ..lineTo(w * 0.68, h * 0.52)
      ..lineTo(w * 0.90, h * 0.34)
      ..lineTo(w * 0.88, h * 0.74)
      ..close();
    canvas.drawPath(path, stroke);
    canvas.drawLine(Offset(w * 0.12, h * 0.82), Offset(w * 0.88, h * 0.82), stroke);
    canvas.drawCircle(Offset(w * 0.5, h * 0.19), w * 0.045, fill);
    canvas.drawCircle(Offset(w * 0.10, h * 0.29), w * 0.04, fill);
    canvas.drawCircle(Offset(w * 0.90, h * 0.29), w * 0.04, fill);
  }

  void _drawGoblet(Canvas canvas, double w, double h, Paint stroke, Paint fill) {
    final cup = Path()
      ..moveTo(w * 0.24, h * 0.18)
      ..lineTo(w * 0.76, h * 0.18)
      ..lineTo(w * 0.76, h * 0.36)
      ..quadraticBezierTo(w * 0.76, h * 0.58, w * 0.5, h * 0.58)
      ..quadraticBezierTo(w * 0.24, h * 0.58, w * 0.24, h * 0.36)
      ..close();
    canvas.drawPath(cup, stroke);
    canvas.drawLine(Offset(w * 0.26, h * 0.32), Offset(w * 0.74, h * 0.32), stroke);
    canvas.drawLine(Offset(w * 0.5, h * 0.58), Offset(w * 0.5, h * 0.84), stroke);
    canvas.drawLine(Offset(w * 0.30, h * 0.84), Offset(w * 0.70, h * 0.84), stroke);
  }

  @override
  bool shouldRepaint(_AvatarGlyphPainter oldDelegate) =>
      oldDelegate.avatarId != avatarId || oldDelegate.ink != ink;
}

class GameInkEmblem extends StatelessWidget {
  const GameInkEmblem({
    super.key,
    required this.gameId,
    this.size = 56,
    this.inkColor,
  });

  final GameId gameId;
  final double size;
  final Color? inkColor;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GameEmblemPainter(
          gameId: gameId,
          ink: inkColor ?? p.cardText,
          accent: p.primary,
          fillBg: p.card,
        ),
      ),
    );
  }
}

class _GameEmblemPainter extends CustomPainter {
  _GameEmblemPainter({
    required this.gameId,
    required this.ink,
    required this.accent,
    required this.fillBg,
  });

  final GameId gameId;
  final Color ink;
  final Color accent;
  final Color fillBg;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink
      ..strokeWidth = math.max(2.0, w * 0.042)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = ink
      ..style = PaintingStyle.fill;

    final bgPaint = Paint()
      ..color = fillBg
      ..style = PaintingStyle.fill;

    switch (gameId) {
      case GameId.cacho:
        // Two overlapping dice
        _drawMiniDie(canvas, Offset(w * 0.34, h * 0.42), w * 0.36, -0.18, 5, stroke, fill, bgPaint);
        _drawMiniDie(canvas, Offset(w * 0.66, h * 0.56), w * 0.36, 0.16, 3, stroke, fill, bgPaint);
        break;
      case GameId.cultura:
        // Hourglass + stopwatch
        final hg = Path()
          ..moveTo(w * 0.22, h * 0.2)
          ..lineTo(w * 0.54, h * 0.2)
          ..lineTo(w * 0.42, h * 0.5)
          ..lineTo(w * 0.54, h * 0.8)
          ..lineTo(w * 0.22, h * 0.8)
          ..lineTo(w * 0.34, h * 0.5)
          ..close();
        canvas.drawPath(hg, stroke);
        canvas.drawLine(Offset(w * 0.18, h * 0.2), Offset(w * 0.58, h * 0.2), stroke);
        canvas.drawLine(Offset(w * 0.18, h * 0.8), Offset(w * 0.58, h * 0.8), stroke);
        // Stopwatch on right
        final watchCenter = Offset(w * 0.68, h * 0.54);
        canvas.drawCircle(watchCenter, w * 0.2, bgPaint);
        canvas.drawCircle(watchCenter, w * 0.2, stroke);
        canvas.drawLine(Offset(w * 0.68, h * 0.34), Offset(w * 0.68, h * 0.24), stroke);
        canvas.drawLine(Offset(w * 0.62, h * 0.24), Offset(w * 0.74, h * 0.24), stroke);
        canvas.drawLine(watchCenter, Offset(w * 0.68, h * 0.40), stroke);
        canvas.drawLine(watchCenter, Offset(w * 0.78, h * 0.54), stroke);
        break;
      case GameId.toddys:
        // Single bold die on left + shot glass on right
        _drawMiniDie(canvas, Offset(w * 0.34, h * 0.50), w * 0.38, -0.10, 5, stroke, fill, bgPaint);
        final glass = Path()
          ..moveTo(w * 0.56, h * 0.36)
          ..lineTo(w * 0.88, h * 0.36)
          ..lineTo(w * 0.82, h * 0.82)
          ..lineTo(w * 0.62, h * 0.82)
          ..close();
        canvas.drawPath(glass, bgPaint);
        canvas.drawPath(glass, stroke);
        final liquid = Path()
          ..moveTo(w * 0.59, h * 0.54)
          ..lineTo(w * 0.85, h * 0.54)
          ..lineTo(w * 0.82, h * 0.82)
          ..lineTo(w * 0.62, h * 0.82)
          ..close();
        canvas.drawPath(liquid, fill);
        break;
      case GameId.chupiolimpiadas:
        // Two dice side by side (sums 2..12)
        _drawMiniDie(canvas, Offset(w * 0.33, h * 0.44), w * 0.34, -0.16, 4, stroke, fill, bgPaint);
        _drawMiniDie(canvas, Offset(w * 0.67, h * 0.58), w * 0.34, 0.14, 6, stroke, fill, bgPaint);
        break;
      case GameId.impostor:
        // Spy hat + incognito glasses mask
        final brim = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.5, h * 0.38), width: w * 0.72, height: h * 0.11),
          Radius.circular(w * 0.05),
        );
        final crown = Path()
          ..moveTo(w * 0.28, h * 0.34)
          ..lineTo(w * 0.34, h * 0.14)
          ..lineTo(w * 0.50, h * 0.18)
          ..lineTo(w * 0.66, h * 0.14)
          ..lineTo(w * 0.72, h * 0.34)
          ..close();
        canvas.drawPath(crown, fill);
        canvas.drawRRect(brim, fill);
        // Glasses
        final leftLens = Offset(w * 0.34, h * 0.60);
        final rightLens = Offset(w * 0.66, h * 0.60);
        canvas.drawCircle(leftLens, w * 0.13, bgPaint);
        canvas.drawCircle(leftLens, w * 0.13, stroke);
        canvas.drawCircle(rightLens, w * 0.13, bgPaint);
        canvas.drawCircle(rightLens, w * 0.13, stroke);
        canvas.drawLine(Offset(w * 0.47, h * 0.60), Offset(w * 0.53, h * 0.60), stroke);
        canvas.drawCircle(leftLens, w * 0.045, fill);
        canvas.drawCircle(rightLens, w * 0.045, fill);
        // Question mark accent on collar
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.5, h * 0.80), width: w * 0.26, height: h * 0.12),
          0,
          math.pi,
          false,
          stroke,
        );
        break;
      case GameId.miradas:
        // Bold printed eye with lashes
        final eyePath = Path()
          ..moveTo(w * 0.12, h * 0.52)
          ..quadraticBezierTo(w * 0.50, h * 0.20, w * 0.88, h * 0.52)
          ..quadraticBezierTo(w * 0.50, h * 0.84, w * 0.12, h * 0.52)
          ..close();
        canvas.drawPath(eyePath, bgPaint);
        canvas.drawPath(eyePath, stroke);
        canvas.drawCircle(Offset(w * 0.50, h * 0.52), w * 0.17, Paint()..color = accent);
        canvas.drawCircle(Offset(w * 0.50, h * 0.52), w * 0.17, stroke);
        canvas.drawCircle(Offset(w * 0.50, h * 0.52), w * 0.075, fill);
        // Eyelashes
        canvas.drawLine(Offset(w * 0.50, h * 0.28), Offset(w * 0.50, h * 0.17), stroke);
        canvas.drawLine(Offset(w * 0.30, h * 0.34), Offset(w * 0.24, h * 0.24), stroke);
        canvas.drawLine(Offset(w * 0.70, h * 0.34), Offset(w * 0.76, h * 0.24), stroke);
        break;
      case GameId.yoNunca:
        // Tall frothy beer glass
        final glass = Path()
          ..moveTo(w * 0.28, h * 0.30)
          ..lineTo(w * 0.72, h * 0.30)
          ..lineTo(w * 0.64, h * 0.84)
          ..lineTo(w * 0.36, h * 0.84)
          ..close();
        canvas.drawPath(glass, bgPaint);
        canvas.drawPath(glass, stroke);
        final darkFill = Path()
          ..moveTo(w * 0.33, h * 0.44)
          ..lineTo(w * 0.67, h * 0.44)
          ..lineTo(w * 0.61, h * 0.78)
          ..lineTo(w * 0.39, h * 0.78)
          ..close();
        canvas.drawPath(darkFill, fill);
        final foam = Path()
          ..moveTo(w * 0.26, h * 0.30)
          ..quadraticBezierTo(w * 0.33, h * 0.14, w * 0.5, h * 0.18)
          ..quadraticBezierTo(w * 0.68, h * 0.14, w * 0.74, h * 0.30);
        canvas.drawPath(foam, stroke);
        break;
      case GameId.quienSoy:
        // Forehead card with bold "?" question mark
        final cardRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.5, h * 0.52), width: w * 0.68, height: h * 0.56),
          Radius.circular(w * 0.09),
        );
        canvas.drawRRect(cardRect, bgPaint);
        canvas.drawRRect(cardRect, stroke);
        // Headband strap behind card
        canvas.drawLine(Offset(w * 0.10, h * 0.52), Offset(w * 0.16, h * 0.52), stroke);
        canvas.drawLine(Offset(w * 0.84, h * 0.52), Offset(w * 0.90, h * 0.52), stroke);
        // Bold "?" inside
        final q = Path()
          ..moveTo(w * 0.40, h * 0.42)
          ..quadraticBezierTo(w * 0.40, h * 0.32, w * 0.50, h * 0.32)
          ..quadraticBezierTo(w * 0.61, h * 0.32, w * 0.61, h * 0.42)
          ..quadraticBezierTo(w * 0.61, h * 0.49, w * 0.50, h * 0.53)
          ..lineTo(w * 0.50, h * 0.59);
        canvas.drawPath(q, stroke);
        canvas.drawCircle(Offset(w * 0.50, h * 0.67), w * 0.042, fill);
        break;
      case GameId.ruleta:
        final c = Offset(w * 0.5, h * 0.52);
        final r = w * 0.36;
        canvas.drawCircle(c, r, stroke);
        canvas.drawCircle(c, r * 0.74, stroke);
        for (int i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            Offset(c.dx + math.cos(a) * r * 0.25, c.dy + math.sin(a) * r * 0.25),
            Offset(c.dx + math.cos(a) * r * 0.74, c.dy + math.sin(a) * r * 0.74),
            stroke,
          );
        }
        canvas.drawCircle(c, r * 0.22, bgPaint);
        canvas.drawCircle(c, r * 0.22, stroke);
        canvas.drawCircle(c, r * 0.07, fill);
        // Top pointer
        final ptr = Path()
          ..moveTo(w * 0.44, h * 0.09)
          ..lineTo(w * 0.56, h * 0.09)
          ..lineTo(w * 0.50, h * 0.21)
          ..close();
        canvas.drawPath(ptr, fill);
        break;
    }
  }

  void _drawMiniDie(
    Canvas canvas,
    Offset center,
    double size,
    double angle,
    int pips,
    Paint stroke,
    Paint fill,
    Paint bgPaint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: size, height: size),
      Radius.circular(size * 0.18),
    );
    canvas.drawRRect(rect, bgPaint);
    canvas.drawRRect(rect, stroke);
    final off = size * 0.25;
    final pr = size * 0.085;
    if (pips == 5) {
      canvas.drawCircle(Offset.zero, pr, fill);
      canvas.drawCircle(Offset(-off, -off), pr, fill);
      canvas.drawCircle(Offset(off, -off), pr, fill);
      canvas.drawCircle(Offset(-off, off), pr, fill);
      canvas.drawCircle(Offset(off, off), pr, fill);
    } else {
      canvas.drawCircle(Offset.zero, pr, fill);
      canvas.drawCircle(Offset(-off, -off), pr, fill);
      canvas.drawCircle(Offset(off, off), pr, fill);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GameEmblemPainter oldDelegate) =>
      oldDelegate.gameId != gameId || oldDelegate.ink != ink;
}

class NavInkIcon extends StatelessWidget {
  const NavInkIcon({
    super.key,
    required this.tab,
    this.size = 24,
    required this.color,
  });

  final AppTab tab;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _NavIconPainter(tab: tab, color: color)),
    );
  }
}

class _NavIconPainter extends CustomPainter {
  _NavIconPainter({required this.tab, required this.color});
  final AppTab tab;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (tab) {
      case AppTab.juegos:
        // Retro gamepad / board controller
        final body = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.1, h * 0.28, w * 0.8, h * 0.50),
          Radius.circular(w * 0.22),
        );
        canvas.drawRRect(body, stroke);
        canvas.drawLine(Offset(w * 0.26, h * 0.53), Offset(w * 0.40, h * 0.53), stroke);
        canvas.drawLine(Offset(w * 0.33, h * 0.46), Offset(w * 0.33, h * 0.60), stroke);
        canvas.drawCircle(Offset(w * 0.65, h * 0.48), w * 0.04, fill);
        canvas.drawCircle(Offset(w * 0.74, h * 0.57), w * 0.04, fill);
        break;
      case AppTab.mesa:
        // Table / lounge bench
        final back = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.16, h * 0.26, w * 0.68, h * 0.32),
          Radius.circular(w * 0.08),
        );
        canvas.drawRRect(back, stroke);
        final seat = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.10, h * 0.50, w * 0.80, h * 0.24),
          Radius.circular(w * 0.06),
        );
        canvas.drawRRect(seat, stroke);
        canvas.drawLine(Offset(w * 0.20, h * 0.74), Offset(w * 0.20, h * 0.84), stroke);
        canvas.drawLine(Offset(w * 0.80, h * 0.74), Offset(w * 0.80, h * 0.84), stroke);
        break;
      case AppTab.reglas:
        // Ruled card / scroll
        final sheet = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.20, h * 0.14, w * 0.60, h * 0.72),
          Radius.circular(w * 0.06),
        );
        canvas.drawRRect(sheet, stroke);
        canvas.drawLine(Offset(w * 0.34, h * 0.34), Offset(w * 0.66, h * 0.34), stroke);
        canvas.drawLine(Offset(w * 0.34, h * 0.50), Offset(w * 0.66, h * 0.50), stroke);
        canvas.drawLine(Offset(w * 0.34, h * 0.66), Offset(w * 0.56, h * 0.66), stroke);
        break;
      case AppTab.perfil:
        // User profile silhouette
        canvas.drawCircle(Offset(w * 0.50, h * 0.32), w * 0.16, stroke);
        final arc = Path()
          ..moveTo(w * 0.20, h * 0.82)
          ..quadraticBezierTo(w * 0.20, h * 0.58, w * 0.50, h * 0.58)
          ..quadraticBezierTo(w * 0.80, h * 0.58, w * 0.80, h * 0.82);
        canvas.drawPath(arc, stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(_NavIconPainter oldDelegate) =>
      oldDelegate.tab != tab || oldDelegate.color != color;
}

class CubileteIllustration extends StatelessWidget {
  const CubileteIllustration({super.key, this.size = 104});
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CubiletePainter(
          ink: p.cardText,
          accent: p.primary,
          fillBg: p.cardAlt,
        ),
      ),
    );
  }
}

class _CubiletePainter extends CustomPainter {
  _CubiletePainter({
    required this.ink,
    required this.accent,
    required this.fillBg,
  });

  final Color ink;
  final Color accent;
  final Color fillBg;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    const leatherBase = Color(0xFF733F20); // Classic Bolivian saddle-brown leather
    const leatherDark = Color(0xFF47230F); // Deep toasted leather shadow / inside
    const leatherLight = Color(0xFF965A34); // Warm worn-leather highlight
    const stitchCream = Color(0xFFF3E7CF); // Thick waxed cream thread

    final stroke = Paint()
      ..color = ink
      ..strokeWidth = math.max(2.2, w * 0.032)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.89), width: w * 0.62, height: h * 0.10),
      Paint()..color = ink.withValues(alpha: 0.24),
    );

    // Mythic Bolivian cylindrical leather cubilete (nearly straight walls, slight waist)
    final body = Path()
      ..moveTo(w * 0.24, h * 0.21)
      ..cubicTo(w * 0.23, h * 0.45, w * 0.24, h * 0.66, w * 0.26, h * 0.82)
      ..quadraticBezierTo(w * 0.50, h * 0.91, w * 0.74, h * 0.82)
      ..cubicTo(w * 0.76, h * 0.66, w * 0.77, h * 0.45, w * 0.76, h * 0.21)
      ..close();

    canvas.drawPath(body, Paint()..color = leatherBase);

    canvas.save();
    canvas.clipPath(body);

    // Warm worn-leather highlight on the left
    canvas.drawRect(
      Rect.fromLTWH(w * 0.22, h * 0.18, w * 0.16, h * 0.76),
      Paint()..color = leatherLight,
    );

    // Deep leather shading on the right
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, h * 0.18, w * 0.20, h * 0.76),
      Paint()..color = leatherDark,
    );

    // Central stitched leather belt/band (classic Bolivian cubilete)
    final bandPath = Path()
      ..moveTo(w * 0.20, h * 0.46)
      ..quadraticBezierTo(w * 0.50, h * 0.53, w * 0.80, h * 0.46)
      ..lineTo(w * 0.80, h * 0.58)
      ..quadraticBezierTo(w * 0.50, h * 0.65, w * 0.20, h * 0.58)
      ..close();
    canvas.drawPath(bandPath, Paint()..color = leatherDark.withValues(alpha: 0.42));
    canvas.drawPath(
      bandPath,
      Paint()
        ..color = ink.withValues(alpha: 0.55)
        ..strokeWidth = math.max(1.4, w * 0.02)
        ..style = PaintingStyle.stroke,
    );

    // Hand-stitched vertical saddle seam (cream waxed thread)
    final stitchPaint = Paint()
      ..color = stitchCream
      ..strokeWidth = math.max(1.5, w * 0.02)
      ..strokeCap = StrokeCap.round;
    for (double y = 0.29; y <= 0.79; y += 0.068) {
      canvas.drawLine(
        Offset(w * 0.49, h * y),
        Offset(w * 0.49, h * (y + 0.032)),
        stitchPaint,
      );
    }

    // Bottom leather base cap & stitching
    final baseCap = Path()
      ..moveTo(w * 0.22, h * 0.76)
      ..quadraticBezierTo(w * 0.50, h * 0.85, w * 0.78, h * 0.76)
      ..lineTo(w * 0.78, h * 0.92)
      ..lineTo(w * 0.22, h * 0.92)
      ..close();
    canvas.drawPath(baseCap, Paint()..color = leatherDark.withValues(alpha: 0.55));
    canvas.restore();

    // Thick ink contour
    canvas.drawPath(body, stroke);

    // Rolled thick leather collar around the top mouth
    final collarRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.215),
      width: w * 0.56,
      height: h * 0.16,
    );
    canvas.drawOval(collarRect, Paint()..color = leatherLight);
    canvas.drawOval(collarRect, stroke);

    // Dark recessed leather interior
    final mouthInner = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.21),
      width: w * 0.44,
      height: h * 0.10,
    );
    canvas.drawOval(mouthInner, Paint()..color = const Color(0xFF261207));
    canvas.drawOval(
      mouthInner,
      Paint()
        ..color = ink.withValues(alpha: 0.8)
        ..strokeWidth = math.max(1.5, w * 0.02)
        ..style = PaintingStyle.stroke,
    );

    // Base leather stitch line
    final baseCurve = Path()
      ..moveTo(w * 0.26, h * 0.76)
      ..quadraticBezierTo(w * 0.50, h * 0.84, w * 0.74, h * 0.76);
    canvas.drawPath(
      baseCurve,
      Paint()
        ..color = ink.withValues(alpha: 0.75)
        ..strokeWidth = math.max(1.8, w * 0.024)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_CubiletePainter oldDelegate) => oldDelegate.ink != ink;
}

class VasoCentroGraphic extends StatelessWidget {
  const VasoCentroGraphic({
    super.key,
    required this.kingsDrawn,
    this.size = 76,
  });

  final int kingsDrawn; // 0..4
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _VasoCentroPainter(
          level: (kingsDrawn.clamp(0, 4)) / 4.0,
          ink: p.onBackground,
          glassFill: p.paperProp,
          liquidColor: kingsDrawn >= 4 ? p.danger : p.primary,
          propInk: p.propInk,
        ),
      ),
    );
  }
}

class _VasoCentroPainter extends CustomPainter {
  _VasoCentroPainter({
    required this.level,
    required this.ink,
    required this.glassFill,
    required this.liquidColor,
    required this.propInk,
  });

  final double level;
  final Color ink;
  final Color glassFill;
  final Color liquidColor;
  final Color propInk;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outer = Path()
      ..moveTo(w * 0.20, h * 0.14)
      ..lineTo(w * 0.80, h * 0.14)
      ..lineTo(w * 0.70, h * 0.88)
      ..lineTo(w * 0.30, h * 0.88)
      ..close();

    canvas.drawPath(outer, Paint()..color = glassFill);

    if (level > 0) {
      canvas.save();
      canvas.clipPath(outer);
      final topY = h * 0.88 - (h * 0.68 * level);
      canvas.drawRect(
        Rect.fromLTRB(0, topY, w, h),
        Paint()..color = liquidColor,
      );
      // Crisp meniscus line
      canvas.drawLine(
        Offset(0, topY),
        Offset(w, topY),
        Paint()
          ..color = propInk
          ..strokeWidth = 2.0,
      );
      canvas.restore();
    }

    // Quarter ruler ticks
    for (int i = 1; i <= 3; i++) {
      final y = h * 0.88 - (h * 0.68 * (i / 4));
      canvas.drawLine(
        Offset(w * 0.32, y),
        Offset(w * 0.44, y),
        Paint()
          ..color = propInk.withValues(alpha: 0.55)
          ..strokeWidth = 1.5,
      );
    }

    canvas.drawPath(
      outer,
      Paint()
        ..color = propInk
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_VasoCentroPainter oldDelegate) =>
      oldDelegate.level != level || oldDelegate.liquidColor != liquidColor;
}

class InkCrownBadge extends StatelessWidget {
  const InkCrownBadge({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CrownFillPainter(
          fill: p.primary,
          ink: p.propInk,
        ),
      ),
    );
  }
}

class _CrownFillPainter extends CustomPainter {
  _CrownFillPainter({required this.fill, required this.ink});
  final Color fill;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.10, h * 0.78)
      ..lineTo(w * 0.08, h * 0.30)
      ..lineTo(w * 0.32, h * 0.52)
      ..lineTo(w * 0.50, h * 0.18)
      ..lineTo(w * 0.68, h * 0.52)
      ..lineTo(w * 0.92, h * 0.30)
      ..lineTo(w * 0.90, h * 0.78)
      ..close();

    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.14), w * 0.055, Paint()..color = ink);
    canvas.drawCircle(Offset(w * 0.08, h * 0.25), w * 0.045, Paint()..color = ink);
    canvas.drawCircle(Offset(w * 0.92, h * 0.25), w * 0.045, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_CrownFillPainter oldDelegate) => oldDelegate.ink != ink;
}

class StarFlourish extends StatelessWidget {
  const StarFlourish({super.key, this.size = 12, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _StarPainter(color ?? p.primary)),
    );
  }
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final path = Path()
      ..moveTo(cx, 0)
      ..quadraticBezierTo(cx, cy, w, cy)
      ..quadraticBezierTo(cx, cy, cx, h)
      ..quadraticBezierTo(cx, cy, 0, cy)
      ..quadraticBezierTo(cx, cy, cx, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => oldDelegate.color != color;
}
