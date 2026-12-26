import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/previa_theme.dart';
import 'ink_icons.dart';

class TactileCard extends StatelessWidget {
  const TactileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderRadius = 14,
    this.shadowOffset = const Offset(3, 3),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final double borderRadius;
  final Offset shadowOffset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? p.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: p.border, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            offset: shadowOffset,
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return box;
    return _PressableWrapper(
      shadowOffset: shadowOffset,
      onTap: onTap!,
      builder: (pressed) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: backgroundColor ?? p.card,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: p.border, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: p.shadow,
              offset: pressed ? const Offset(1, 1) : shadowOffset,
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _PressableWrapper extends StatefulWidget {
  const _PressableWrapper({
    required this.onTap,
    required this.shadowOffset,
    required this.builder,
  });

  final VoidCallback onTap;
  final Offset shadowOffset;
  final Widget Function(bool pressed) builder;

  @override
  State<_PressableWrapper> createState() => _PressableWrapperState();
}

class _PressableWrapperState extends State<_PressableWrapper> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 65),
        transform: Matrix4.translationValues(
          _pressed ? 2.0 : 0.0,
          _pressed ? 2.0 : 0.0,
          0,
        ),
        child: widget.builder(_pressed),
      ),
    );
  }
}

class NotchedTicketCard extends StatelessWidget {
  const NotchedTicketCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.notchRadius = 11,
    this.scallopSides = false,
    this.doubleInnerLine = false,
    this.backgroundColor,
    this.shadowOffset = const Offset(3.5, 3.5),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double notchRadius;
  final bool scallopSides;
  final bool doubleInnerLine;
  final Color? backgroundColor;
  final Offset shadowOffset;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return CustomPaint(
      painter: _NotchedTicketPainter(
        fillColor: backgroundColor ?? p.card,
        borderColor: p.border,
        shadowColor: p.shadow,
        notchRadius: notchRadius,
        scallopSides: scallopSides,
        doubleInnerLine: doubleInnerLine,
        shadowOffset: shadowOffset,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _NotchedTicketPainter extends CustomPainter {
  _NotchedTicketPainter({
    required this.fillColor,
    required this.borderColor,
    required this.shadowColor,
    required this.notchRadius,
    required this.scallopSides,
    required this.doubleInnerLine,
    required this.shadowOffset,
  });

  final Color fillColor;
  final Color borderColor;
  final Color shadowColor;
  final double notchRadius;
  final bool scallopSides;
  final bool doubleInnerLine;
  final Offset shadowOffset;

  Path _buildTicketPath(Size size) {
    final w = size.width;
    final h = size.height;
    final r = notchRadius.clamp(6.0, math.min(w, h) * 0.25);

    final path = Path()..moveTo(r, 0);

    // Top edge
    path.lineTo(w - r, 0);
    // Top-right inverted notch
    path.arcToPoint(
      Offset(w, r),
      radius: Radius.circular(r),
      clockwise: false,
    );

    // Right edge (with optional perforations)
    if (scallopSides && h > 64) {
      final usable = h - 2 * r;
      final count = math.max(3, (usable / 22).floor());
      final step = usable / count;
      final sr = math.min(5.0, step * 0.28);
      for (int i = 0; i < count; i++) {
        final yStart = r + i * step;
        final mid = yStart + step / 2;
        path.lineTo(w, mid - sr);
        path.arcToPoint(
          Offset(w, mid + sr),
          radius: Radius.circular(sr),
          clockwise: false,
        );
      }
    }
    path.lineTo(w, h - r);

    // Bottom-right inverted notch
    path.arcToPoint(
      Offset(w - r, h),
      radius: Radius.circular(r),
      clockwise: false,
    );

    // Bottom edge
    path.lineTo(r, h);

    // Bottom-left inverted notch
    path.arcToPoint(
      Offset(0, h - r),
      radius: Radius.circular(r),
      clockwise: false,
    );

    // Left edge (with optional perforations)
    if (scallopSides && h > 64) {
      final usable = h - 2 * r;
      final count = math.max(3, (usable / 22).floor());
      final step = usable / count;
      final sr = math.min(5.0, step * 0.28);
      for (int i = count - 1; i >= 0; i--) {
        final yStart = r + i * step;
        final mid = yStart + step / 2;
        path.lineTo(0, mid + sr);
        path.arcToPoint(
          Offset(0, mid - sr),
          radius: Radius.circular(sr),
          clockwise: false,
        );
      }
    }
    path.lineTo(0, r);

    // Top-left inverted notch
    path.arcToPoint(
      Offset(r, 0),
      radius: Radius.circular(r),
      clockwise: false,
    );
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildTicketPath(size);

    // Solid offset hard shadow
    canvas.save();
    canvas.translate(shadowOffset.dx, shadowOffset.dy);
    canvas.drawPath(path, Paint()..color = shadowColor);
    canvas.restore();

    // Fill
    canvas.drawPath(path, Paint()..color = fillColor);

    // Optional delicate inner hairline frame
    if (doubleInnerLine) {
      final inset = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
      canvas.drawRect(
        inset,
        Paint()
          ..color = borderColor.withValues(alpha: 0.45)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke,
      );
    }

    // Thick ink stroke
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_NotchedTicketPainter old) =>
      old.fillColor != fillColor ||
      old.borderColor != borderColor ||
      old.shadowColor != shadowColor ||
      old.scallopSides != scallopSides;
}

class CrestArchCard extends StatelessWidget {
  const CrestArchCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return CustomPaint(
      painter: _CrestArchPainter(
        fill: p.card,
        border: p.border,
        shadow: p.shadow,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        child: child,
      ),
    );
  }
}

class _CrestArchPainter extends CustomPainter {
  _CrestArchPainter({
    required this.fill,
    required this.border,
    required this.shadow,
  });

  final Color fill;
  final Color border;
  final Color shadow;

  Path _buildCrestPath(
    Size size, {
    double inset = 0.0,
    double topDrop = 46.0,
    double cornerRadius = 18.0,
  }) {
    final left = inset;
    final right = size.width - inset;
    final bottom = size.height - inset;
    final w = right - left;
    final archW = (size.width * 0.48) - inset * 2;
    final archStart = left + (w - archW) / 2;
    final archEnd = archStart + archW;
    final td = topDrop + inset * 0.4;
    final r = (cornerRadius - inset * 0.4).clamp(6.0, 24.0);

    return Path()
      ..moveTo(left + r, td)
      ..lineTo(archStart, td)
      ..arcToPoint(
        Offset(archEnd, td),
        radius: Radius.circular(archW * 0.52),
        clockwise: true,
      )
      ..lineTo(right - r, td)
      ..quadraticBezierTo(right, td, right, td + r)
      ..lineTo(right, bottom - r)
      ..quadraticBezierTo(right, bottom, right - r, bottom)
      ..lineTo(left + r, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - r)
      ..lineTo(left, td + r)
      ..quadraticBezierTo(left, td, left + r, td)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _buildCrestPath(size);
    canvas.save();
    canvas.translate(4, 4);
    canvas.drawPath(outer, Paint()..color = shadow);
    canvas.restore();

    canvas.drawPath(outer, Paint()..color = fill);
    canvas.drawPath(
      outer,
      Paint()
        ..color = border
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    // Inner double hairline following the exact crest + arch contour
    final inner = _buildCrestPath(size, inset: 7.5);
    canvas.drawPath(
      inner,
      Paint()
        ..color = border.withValues(alpha: 0.65)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CrestArchPainter old) =>
      old.fill != fill || old.border != border;
}

class StampBadge extends StatelessWidget {
  const StampBadge({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.borderColor,
    this.fontSize = 11,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.mono = false,
  });

  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final Color? borderColor;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final bg = backgroundColor ?? p.primary;
    final fg = textColor ?? p.primaryInk;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor ?? p.border, width: 1.8),
      ),
      child: Text(
        label,
        style: mono
            ? PreviaTypography.mono(fg, size: fontSize)
            : PreviaTypography.display(fg, size: fontSize, letterSpacing: 0.9),
      ),
    );
  }
}

class StarTitle extends StatelessWidget {
  const StarTitle({
    super.key,
    required this.text,
    this.color,
    this.fontSize = 22,
  });

  final String text;
  final Color? color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final c = color ?? p.cardText;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const StarFlourish(size: 13),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: PreviaTypography.display(c, size: fontSize, letterSpacing: 1.1),
          ),
        ),
        const SizedBox(width: 8),
        const StarFlourish(size: 13),
      ],
    );
  }
}
