import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/previa_theme.dart';

class WoodcutPlayingCard extends StatelessWidget {
  const WoodcutPlayingCard({
    super.key,
    required this.card,
    this.faceDown = false,
    this.width = 164,
    this.height = 232,
  });

  final PlayingCard? card;
  final bool faceDown;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final paper = p.paperProp;
    final ink = p.propInk;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border, width: 2.8),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            offset: const Offset(4, 4),
          ),
        ],
      ),
      child: faceDown || card == null
          ? _buildBack(p, paper, ink)
          : _buildFront(p, card!, paper, ink),
    );
  }

  Widget _buildBack(PreviaPalette p, Color paper, Color ink) {
    return Padding(
      padding: const EdgeInsets.all(9),
      child: Container(
        decoration: BoxDecoration(
          color: p.primary,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ink, width: 2.0),
        ),
        child: CustomPaint(
          painter: _CardBackPainter(ink: ink, paper: paper, crimson: p.danger),
        ),
      ),
    );
  }

  Widget _buildFront(
    PreviaPalette p,
    PlayingCard c,
    Color paper,
    Color ink,
  ) {
    final suitColor = c.suit.isRed ? p.danger : ink;
    final isCourt = c.rank == 'J' || c.rank == 'Q' || c.rank == 'K';
    final isAce = c.rank == 'A';

    return Stack(
      children: [
        // Subtle inner card border
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: ink.withValues(alpha: 0.2), width: 1),
              ),
            ),
          ),
        ),
        // Top-left corner rank + suit
        Positioned(
          top: 8,
          left: 10,
          child: _CornerIndex(rank: c.rank, suit: c.suit.symbol, color: suitColor, scale: width / 164),
        ),
        // Bottom-right rotated rank + suit
        Positioned(
          bottom: 8,
          right: 10,
          child: Transform.rotate(
            angle: 3.14159265,
            child: _CornerIndex(rank: c.rank, suit: c.suit.symbol, color: suitColor, scale: width / 164),
          ),
        ),
        // Center art
        Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width * 0.19,
              vertical: height * 0.15,
            ),
            child: isCourt
                ? _CourtWoodcutArt(
                    rank: c.rank,
                    suit: c.suit,
                    ink: ink,
                    crimson: p.danger,
                    mustard: p.primary,
                    paper: paper,
                  )
                : isAce
                    ? _AceEmblem(suit: c.suit, color: suitColor, ink: ink)
                    : _PipGrid(
                        count: c.numericValue,
                        suitSymbol: c.suit.symbol,
                        color: suitColor,
                        compact: width < 140,
                      ),
          ),
        ),
      ],
    );
  }
}

class _CornerIndex extends StatelessWidget {
  const _CornerIndex({
    required this.rank,
    required this.suit,
    required this.color,
    required this.scale,
  });

  final String rank;
  final String suit;
  final Color color;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final s = scale.clamp(0.72, 1.15);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          rank,
          style: PreviaTypography.display(
            color,
            size: 24 * s,
            weight: FontWeight.w800,
            height: 0.95,
          ),
        ),
        Text(
          suit,
          style: TextStyle(
            fontSize: 16 * s,
            height: 0.95,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _AceEmblem extends StatelessWidget {
  const _AceEmblem({required this.suit, required this.color, required this.ink});
  final CardSuit suit;
  final Color color;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ink, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        suit.symbol,
        style: TextStyle(
          fontSize: 52,
          color: color,
          height: 1.0,
        ),
      ),
    );
  }
}

class _PipGrid extends StatelessWidget {
  const _PipGrid({
    required this.count,
    required this.suitSymbol,
    required this.color,
    required this.compact,
  });

  final int count;
  final String suitSymbol;
  final Color color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final fontSize = compact ? 15.0 : 19.0;
    final cols = count <= 3 ? 1 : 2;
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        runAlignment: WrapAlignment.center,
        spacing: cols == 1 ? 0 : (compact ? 10 : 16),
        runSpacing: count > 7 ? (compact ? 2 : 5) : (compact ? 6 : 10),
        children: List.generate(
          count,
          (_) => Text(
            suitSymbol,
            style: TextStyle(
              fontSize: fontSize,
              color: color,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _CourtWoodcutArt extends StatelessWidget {
  const _CourtWoodcutArt({
    required this.rank,
    required this.suit,
    required this.ink,
    required this.crimson,
    required this.mustard,
    required this.paper,
  });

  final String rank;
  final CardSuit suit;
  final Color ink;
  final Color crimson;
  final Color mustard;
  final Color paper;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: paper,
        border: Border.all(color: ink, width: 2),
      ),
      child: CustomPaint(
        painter: _WoodcutCourtPainter(
          rank: rank,
          suit: suit,
          ink: ink,
          crimson: crimson,
          mustard: mustard,
          paper: paper,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _WoodcutCourtPainter extends CustomPainter {
  _WoodcutCourtPainter({
    required this.rank,
    required this.suit,
    required this.ink,
    required this.crimson,
    required this.mustard,
    required this.paper,
  });

  final String rank;
  final CardSuit suit;
  final Color ink;
  final Color crimson;
  final Color mustard;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stroke = Paint()
      ..color = ink
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    // Split horizontal woodcut band
    canvas.drawLine(Offset(0, h * 0.5), Offset(w, h * 0.5), stroke);

    void drawHalf(bool flipped) {
      canvas.save();
      if (flipped) {
        canvas.translate(w, h);
        canvas.rotate(3.14159265);
      }

      // Tunic/shoulders
      final tunic = Path()
        ..moveTo(w * 0.14, h * 0.50)
        ..lineTo(w * 0.24, h * 0.30)
        ..lineTo(w * 0.76, h * 0.30)
        ..lineTo(w * 0.86, h * 0.50)
        ..close();
      canvas.drawPath(
        tunic,
        Paint()..color = suit.isRed ? crimson : mustard,
      );
      canvas.drawPath(tunic, stroke);

      // Sash stripe
      final sash = Path()
        ..moveTo(w * 0.38, h * 0.30)
        ..lineTo(w * 0.62, h * 0.30)
        ..lineTo(w * 0.56, h * 0.50)
        ..lineTo(w * 0.44, h * 0.50)
        ..close();
      canvas.drawPath(sash, Paint()..color = mustard);
      canvas.drawPath(sash, stroke);

      // Head
      final headRect = Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.22),
        width: w * 0.26,
        height: h * 0.12,
      );
      canvas.drawOval(headRect, Paint()..color = paper);
      canvas.drawOval(headRect, stroke);

      // Eyes
      canvas.drawCircle(Offset(w * 0.45, h * 0.21), 1.4, Paint()..color = ink);
      canvas.drawCircle(Offset(w * 0.55, h * 0.21), 1.4, Paint()..color = ink);

      // Crown or Beret depending on J / Q / K
      if (rank == 'K' || rank == 'Q') {
        final crown = Path()
          ..moveTo(w * 0.34, h * 0.17)
          ..lineTo(w * 0.34, h * 0.08)
          ..lineTo(w * 0.44, h * 0.13)
          ..lineTo(w * 0.50, h * 0.06)
          ..lineTo(w * 0.56, h * 0.13)
          ..lineTo(w * 0.66, h * 0.08)
          ..lineTo(w * 0.66, h * 0.17)
          ..close();
        canvas.drawPath(crown, Paint()..color = mustard);
        canvas.drawPath(crown, stroke);
      } else {
        final cap = Path()
          ..moveTo(w * 0.34, h * 0.17)
          ..quadraticBezierTo(w * 0.50, h * 0.06, w * 0.68, h * 0.14)
          ..lineTo(w * 0.66, h * 0.17)
          ..close();
        canvas.drawPath(cap, Paint()..color = crimson);
        canvas.drawPath(cap, stroke);
      }

      // Scepter / sword detail
      canvas.drawLine(Offset(w * 0.24, h * 0.12), Offset(w * 0.24, h * 0.44), stroke);
      canvas.drawCircle(Offset(w * 0.24, h * 0.10), 3.2, Paint()..color = mustard);
      canvas.drawCircle(Offset(w * 0.24, h * 0.10), 3.2, stroke);

      canvas.restore();
    }

    drawHalf(false);
    drawHalf(true);
  }

  @override
  bool shouldRepaint(_WoodcutCourtPainter oldDelegate) =>
      oldDelegate.rank != rank || oldDelegate.suit != suit;
}

class _CardBackPainter extends CustomPainter {
  _CardBackPainter({
    required this.ink,
    required this.paper,
    required this.crimson,
  });

  final Color ink;
  final Color paper;
  final Color crimson;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stroke = Paint()
      ..color = ink
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    // Crosshatch diamonds inside back
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    const step = 18.0;
    for (double x = -h; x < w + h; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + h, h), stroke);
      canvas.drawLine(Offset(x, 0), Offset(x - h, h), stroke);
    }
    canvas.restore();

    // Central coaster seal
    final center = Offset(w / 2, h / 2);
    canvas.drawCircle(center, w * 0.25, Paint()..color = paper);
    canvas.drawCircle(center, w * 0.25, Paint()
      ..color = ink
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke);
    canvas.drawCircle(center, w * 0.16, Paint()..color = crimson);
    canvas.drawCircle(center, w * 0.16, Paint()
      ..color = ink
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(_CardBackPainter oldDelegate) => oldDelegate.ink != ink;
}
