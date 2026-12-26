import 'package:flutter/material.dart';

enum PreviaThemeId {
  pano('pano', 'PAÑO'),
  papel('papel', 'PAPEL'),
  pizarra('pizarra', 'PIZARRA');

  const PreviaThemeId(this.id, this.label);
  final String id;
  final String label;

  static PreviaThemeId fromId(String? value) {
    return PreviaThemeId.values.firstWhere(
      (e) => e.id == value,
      orElse: () => PreviaThemeId.pano,
    );
  }
}

@immutable
class PreviaPalette {
  const PreviaPalette({
    required this.id,
    required this.background,
    required this.patternStroke,
    required this.card,
    required this.cardAlt,
    required this.inputBg,
    required this.ink,
    required this.border,
    required this.shadow,
    required this.cardText,
    required this.mutedText,
    required this.onBackground,
    required this.primary,
    required this.primaryInk,
    required this.danger,
    required this.dangerInk,
    required this.success,
    required this.successInk,
    required this.slate,
    required this.navBg,
    required this.headerBg,
    required this.paperProp,
    required this.propInk,
  });

  final PreviaThemeId id;
  final Color background;
  final Color patternStroke;
  final Color card;
  final Color cardAlt;
  final Color inputBg;
  final Color ink;
  final Color border;
  final Color shadow;
  final Color cardText;
  final Color mutedText;
  final Color onBackground;
  final Color primary;
  final Color primaryInk;
  final Color danger;
  final Color dangerInk;
  final Color success;
  final Color successInk;
  final Color slate;
  final Color navBg;
  final Color headerBg;
  final Color paperProp;
  final Color propInk;

  bool get isDark => id == PreviaThemeId.pizarra;

  static const PreviaPalette pano = PreviaPalette(
    id: PreviaThemeId.pano,
    background: Color(0xFF1E4D3B),
    patternStroke: Color(0xFF28604B),
    card: Color(0xFFF4ECD8),
    cardAlt: Color(0xFFE9DEC3),
    inputBg: Color(0xFFFAF6EC),
    ink: Color(0xFF141715),
    border: Color(0xFF141715),
    shadow: Color(0xFF141715),
    cardText: Color(0xFF141715),
    mutedText: Color(0xFF4E5855),
    onBackground: Color(0xFFF4ECD8),
    primary: Color(0xFFD99B26),
    primaryInk: Color(0xFF141715),
    danger: Color(0xFFB83B2A),
    dangerInk: Color(0xFFF4ECD8),
    success: Color(0xFF1E4D3B),
    successInk: Color(0xFFF4ECD8),
    slate: Color(0xFF4E5855),
    navBg: Color(0xFFF4ECD8),
    headerBg: Color(0xFFF4ECD8),
    paperProp: Color(0xFFF4ECD8),
    propInk: Color(0xFF141715),
  );

  static const PreviaPalette papel = PreviaPalette(
    id: PreviaThemeId.papel,
    background: Color(0xFFE8DEC5),
    patternStroke: Color(0xFFD7CAAF),
    card: Color(0xFFFAF4E6),
    cardAlt: Color(0xFFEDE2C9),
    inputBg: Color(0xFFFFFDF8),
    ink: Color(0xFF141715),
    border: Color(0xFF141715),
    shadow: Color(0xFF141715),
    cardText: Color(0xFF141715),
    mutedText: Color(0xFF4E5855),
    onBackground: Color(0xFF141715),
    primary: Color(0xFFD99B26),
    primaryInk: Color(0xFF141715),
    danger: Color(0xFFB83B2A),
    dangerInk: Color(0xFFFAF4E6),
    success: Color(0xFF1E4D3B),
    successInk: Color(0xFFFAF4E6),
    slate: Color(0xFF4E5855),
    navBg: Color(0xFFFAF4E6),
    headerBg: Color(0xFFFAF4E6),
    paperProp: Color(0xFFFAF4E6),
    propInk: Color(0xFF141715),
  );

  static const PreviaPalette pizarra = PreviaPalette(
    id: PreviaThemeId.pizarra,
    background: Color(0xFF1D2120),
    patternStroke: Color(0xFF282E2C),
    card: Color(0xFF272D2B),
    cardAlt: Color(0xFF1F2422),
    inputBg: Color(0xFF181C1B),
    ink: Color(0xFFEFE7D4),
    border: Color(0xFFEFE7D4),
    shadow: Color(0xFF0A0C0B),
    cardText: Color(0xFFEFE7D4),
    mutedText: Color(0xFFB6B0A0),
    onBackground: Color(0xFFEFE7D4),
    primary: Color(0xFFD99B26),
    primaryInk: Color(0xFF141715),
    danger: Color(0xFFB83B2A),
    dangerInk: Color(0xFFEFE7D4),
    success: Color(0xFF2A624B),
    successInk: Color(0xFFEFE7D4),
    slate: Color(0xFF4E5855),
    navBg: Color(0xFF232826),
    headerBg: Color(0xFF232826),
    paperProp: Color(0xFFEFE7D4),
    propInk: Color(0xFF141715),
  );

  static PreviaPalette ofId(PreviaThemeId id) {
    switch (id) {
      case PreviaThemeId.pano:
        return pano;
      case PreviaThemeId.papel:
        return papel;
      case PreviaThemeId.pizarra:
        return pizarra;
    }
  }
}

class PreviaTypography {
  static TextStyle display(
    Color color, {
    double size = 24,
    FontWeight weight = FontWeight.w800,
    double letterSpacing = 0.8,
    double height = 1.05,
  }) {
    return TextStyle(
      fontFamily: 'BarlowCondensed',
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
    );
  }

  static TextStyle body(
    Color color, {
    double size = 14,
    FontWeight weight = FontWeight.w500,
    double height = 1.35,
  }) {
    return TextStyle(
      fontFamily: 'Rubik',
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color,
    );
  }

  static TextStyle mono(
    Color color, {
    double size = 18,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 1.4,
    double height = 1.1,
  }) {
    return TextStyle(
      fontFamily: 'CourierPrime',
      fontSize: size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
    );
  }
}

class PreviaThemeScope extends InheritedWidget {
  const PreviaThemeScope({
    super.key,
    required this.palette,
    required super.child,
  });

  final PreviaPalette palette;

  static PreviaPalette of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<PreviaThemeScope>();
    return scope?.palette ?? PreviaPalette.pano;
  }

  @override
  bool updateShouldNotify(PreviaThemeScope oldWidget) =>
      palette.id != oldWidget.palette.id;
}

class FeltDiamondPainter extends CustomPainter {
  FeltDiamondPainter({
    required this.strokeColor,
    required this.isPizarra,
  });

  final Color strokeColor;
  final bool isPizarra;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor.withValues(alpha: isPizarra ? 0.55 : 0.42)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const double step = 46;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(x, 0),
        Offset(x - size.height, size.height),
        paint,
      );
    }

    // Subtle secondary dot at diamond intersections for tactile woven print feel
    final dotPaint = Paint()
      ..color = strokeColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    for (double y = 0; y <= size.height; y += step / 2) {
      final offset = ((y / (step / 2)).round().isOdd) ? step / 2 : 0.0;
      for (double x = offset; x <= size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.9, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(FeltDiamondPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor || oldDelegate.isPizarra != isPizarra;
}
