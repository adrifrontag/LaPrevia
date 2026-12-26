import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class LaRuletaScreen extends StatefulWidget {
  const LaRuletaScreen({super.key});

  @override
  State<LaRuletaScreen> createState() => _LaRuletaScreenState();
}

class _LaRuletaScreenState extends State<LaRuletaScreen>
    with SingleTickerProviderStateMixin {
  final math.Random _rand = math.Random();
  late final Ticker _ticker;

  final ValueNotifier<double> _angle = ValueNotifier<double>(0.0);
  double _velocity = 0.0; // rad/sec
  bool _spinning = false;
  int _lastSliceIdx = -1;
  Duration? _lastElapsed;
  RouletteSlice? _winner;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _angle.dispose();
    super.dispose();
  }

  List<RouletteSlice> _activeSlices(AppState state) {
    final all = state.decks.rouletteSlices;
    return all.isEmpty
        ? [
            const RouletteSlice(
              id: 'fallback1',
              label: 'TOMA 1',
              detail: 'Toma 1 trago',
              intensity: TableIntensity.soft,
              colorKey: 'mustard',
              drinkDelta: 1,
            ),
            const RouletteSlice(
              id: 'fallback2',
              label: 'REPARTE',
              detail: 'Reparte 2 tragos',
              intensity: TableIntensity.soft,
              colorKey: 'cream',
            ),
          ]
        : all;
  }

  int _sliceAtPointer(double angle, int count) {
    if (count <= 0) return 0;
    final step = (2 * math.pi) / count;
    // Pointer is at top (-pi/2). Slice i starts at -pi/2 - step/2 + i*step + angle
    final normalized = ((-angle) % (2 * math.pi) + 2 * math.pi) % (2 * math.pi);
    final shifted = (normalized + step / 2) % (2 * math.pi);
    return (shifted / step).floor() % count;
  }

  void _spinWheel() {
    if (_spinning) return;
    final slices = _activeSlices(context.read<AppState>());
    setState(() {
      _spinning = true;
      _winner = null;
      _velocity = 18.0 + _rand.nextDouble() * 11.0; // rad/s
      _lastElapsed = null;
      _lastSliceIdx = _sliceAtPointer(_angle.value, slices.length);
    });
    SoundService.instance.play(PreviaSfx.tap);
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    if (!_spinning) return;
    if (_lastElapsed == null) {
      _lastElapsed = elapsed;
      return;
    }
    final dt = ((elapsed - _lastElapsed!).inMicroseconds / 1e6).clamp(0.001, 0.05);
    _lastElapsed = elapsed;

    final state = context.read<AppState>();
    final slices = _activeSlices(state);

    final nextAngle = _angle.value + _velocity * dt;
    // Exponential friction decay with smooth low-speed tail
    final decay = math.pow(0.28, dt).toDouble();
    final nextVel = _velocity * decay - 0.55 * dt;

    final currentIdx = _sliceAtPointer(nextAngle, slices.length);
    if (currentIdx != _lastSliceIdx) {
      _lastSliceIdx = currentIdx;
      SoundService.instance.play(PreviaSfx.wheelTick);
    }

    if (nextVel <= 0.14) {
      _ticker.stop();
      final finalIdx = _sliceAtPointer(nextAngle, slices.length);
      final win = slices[finalIdx];
      _angle.value = nextAngle;
      setState(() {
        _velocity = 0;
        _spinning = false;
        _winner = win;
      });
      SoundService.instance.play(PreviaSfx.wheelWin);

      // Automatically record drink penalty if slice carries drinkDelta and table tracks drinks
      final table = state.activeTable;
      if (table != null) {
        if (table.trackDrinks && win.drinkDelta > 0) {
          state.addPlayerDrink(table.activePlayer.id, win.drinkDelta);
        }
        state.advanceTurn();
      }
    } else {
      _angle.value = nextAngle;
      _velocity = nextVel;
    }
  }

  Future<void> _openEditorModal() async {
    final labelCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    String selectedColor = 'mustard';
    TableIntensity intensity = TableIntensity.normal;

    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Consumer<AppState>(
              builder: (ctx, state, _) {
                final p = PreviaThemeScope.of(ctx);
                final slices = state.decks.rouletteSlices;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const StarTitle(text: 'EDITAR RULETA', fontSize: 22),
                    const SizedBox(height: 10),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          ...slices.map((s) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: p.cardAlt,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: p.border, width: 1.6),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _resolveSliceColor(s.colorKey, p),
                                      border: Border.all(color: p.border, width: 1.4),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.label,
                                          style: PreviaTypography.display(p.cardText, size: 15),
                                        ),
                                        Text(
                                          s.detail,
                                          style: PreviaTypography.body(p.mutedText, size: 11.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => state.removeRouletteSlice(s.id),
                                    child: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 20,
                                      color: p.danger,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 10),
                          TactileInput(
                            label: 'NUEVO GAJO (TÍTULO CORTO)',
                            controller: labelCtrl,
                            hintText: 'Ej. FONDO',
                            maxLength: 14,
                          ),
                          const SizedBox(height: 8),
                          TactileInput(
                            label: 'DESCRIPCIÓN DEL RESULTADO',
                            controller: detailCtrl,
                            hintText: 'Ej. Fondo blanco o 3 tragos',
                            maxLength: 60,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'COLOR DEL GAJO',
                            style: PreviaTypography.display(p.cardText, size: 13),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: ['mustard', 'cream', 'crimson', 'slate', 'green']
                                .map((ck) {
                              final c = _resolveSliceColor(ck, p);
                              final active = ck == selectedColor;
                              return GestureDetector(
                                onTap: () => setModalState(() => selectedColor = ck),
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: c,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: p.border,
                                      width: active ? 3.2 : 1.6,
                                    ),
                                  ),
                                  child: active
                                      ? Icon(
                                          Icons.check,
                                          size: 16,
                                          color: _contrastInk(c, p),
                                        )
                                      : null,
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          TactileSegmented<TableIntensity>(
                            options: const [
                              (value: TableIntensity.soft, label: 'SUAVE'),
                              (value: TableIntensity.normal, label: 'NORMAL'),
                              (value: TableIntensity.spicy, label: 'PICANTE'),
                            ],
                            selected: intensity,
                            onSelected: (v) => setModalState(() => intensity = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton(
                            label: 'AGREGAR GAJO',
                            variant: TactileVariant.primary,
                            height: 42,
                            fontSize: 15,
                            onPressed: () async {
                              final lbl = labelCtrl.text.trim().toUpperCase();
                              if (lbl.isEmpty) return;
                              final det = detailCtrl.text.trim().isEmpty
                                  ? lbl
                                  : detailCtrl.text.trim();
                              await state.addRouletteSlice(
                                RouletteSlice(
                                  id: 'r_${DateTime.now().millisecondsSinceEpoch}',
                                  label: lbl,
                                  detail: det,
                                  intensity: intensity,
                                  colorKey: selectedColor,
                                ),
                              );
                              labelCtrl.clear();
                              detailCtrl.clear();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        TactileButton(
                          label: 'LISTO',
                          variant: TactileVariant.secondary,
                          expand: false,
                          height: 42,
                          fontSize: 15,
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );

    labelCtrl.dispose();
    detailCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    final slices = _activeSlices(state);
    final turnName = table?.activePlayer.nickname.toUpperCase() ?? 'MESA';

    return Column(
      children: [
        PreviaTopBar(
          title: 'LA RULETA',
          onBack: state.exitActiveGame,
          trailing: GestureDetector(
            onTap: _spinning
                ? null
                : () {
                    SoundService.instance.play(PreviaSfx.tap);
                    _openEditorModal();
                  },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.cardAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border, width: 2),
              ),
              child: Text(
                'EDITAR',
                style: PreviaTypography.display(p.cardText, size: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
            child: Column(
              children: [
                StampBadge(
                  label: 'TURNO: $turnName',
                  backgroundColor: p.card,
                  textColor: p.cardText,
                  fontSize: 13,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                ),
                const SizedBox(height: 12),

                // Matte Flat Printed Roulette Canvas (isolated in RepaintBoundary)
                RepaintBoundary(
                  child: SizedBox(
                    width: 300,
                    height: 308,
                    child: ValueListenableBuilder<double>(
                      valueListenable: _angle,
                      builder: (context, angle, _) {
                        return CustomPaint(
                          painter: _RouletteWheelPainter(
                            slices: slices,
                            angle: angle,
                            palette: p,
                          ),
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Result Card
                NotchedTicketCard(
                  doubleInnerLine: true,
                  notchRadius: 10,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    children: [
                      Text(
                        'RESULTADO:',
                        style: PreviaTypography.display(p.mutedText, size: 15),
                      ),
                      const SizedBox(height: 4),
                      StarTitle(
                        text: _spinning
                            ? 'GIRANDO...'
                            : (_winner?.detail.toUpperCase() ??
                                'TOCA GIRAR RULETA'),
                        fontSize: 21,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                TactileButton(
                  label: _spinning ? 'GIRANDO...' : 'GIRAR RULETA',
                  variant: TactileVariant.primary,
                  height: 52,
                  fontSize: 21,
                  disabled: _spinning,
                  onPressed: _spinWheel,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RouletteWheelPainter extends CustomPainter {
  _RouletteWheelPainter({
    required this.slices,
    required this.angle,
    required this.palette,
  });

  final List<RouletteSlice> slices;
  final double angle;
  final PreviaPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 6);
    final outerR = math.min(size.width, size.height) * 0.46;
    final wheelR = outerR * 0.90;
    final count = slices.length;
    final step = (2 * math.pi) / count;

    // Hard offset shadow beneath wheel
    canvas.drawCircle(
      center + const Offset(4, 5),
      outerR,
      Paint()..color = palette.shadow,
    );

    // Outer cream/chalk ring
    canvas.drawCircle(
      center,
      outerR,
      Paint()..color = palette.paperProp,
    );
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = palette.border
        ..strokeWidth = 3.2
        ..style = PaintingStyle.stroke,
    );

    // Draw slices
    for (int i = 0; i < count; i++) {
      final slice = slices[i];
      final start = -math.pi / 2 - step / 2 + i * step + angle;
      final fill = _resolveSliceColor(slice.colorKey, palette);
      final textColor = _contrastInk(fill, palette);

      final wedgeRect = Rect.fromCircle(center: center, radius: wheelR);
      canvas.drawArc(wedgeRect, start, step, true, Paint()..color = fill);
      canvas.drawArc(
        wedgeRect,
        start,
        step,
        true,
        Paint()
          ..color = palette.propInk
          ..strokeWidth = 2.6
          ..style = PaintingStyle.stroke,
      );

      // Slice text aligned radially
      final midAngle = start + step / 2;
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(midAngle);

      final tp = TextPainter(
        text: TextSpan(
          text: slice.label,
          style: PreviaTypography.display(
            textColor,
            size: count > 8 ? 14 : 18,
            letterSpacing: 0.7,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: wheelR * 0.62);

      tp.paint(
        canvas,
        Offset(wheelR * 0.56 - tp.width / 2, -tp.height / 2),
      );
      canvas.restore();
    }

    // Outer wheel ring border + brass rivets
    canvas.drawCircle(
      center,
      wheelR,
      Paint()
        ..color = palette.propInk
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke,
    );
    final rivetR = (outerR + wheelR) / 2;
    for (int i = 0; i < 12; i++) {
      final a = i * (2 * math.pi / 12) + angle;
      canvas.drawCircle(
        Offset(center.dx + math.cos(a) * rivetR, center.dy + math.sin(a) * rivetR),
        2.3,
        Paint()..color = palette.propInk,
      );
    }

    // Central compass hub
    final hubR = wheelR * 0.21;
    canvas.drawCircle(center, hubR, Paint()..color = palette.paperProp);
    canvas.drawCircle(
      center,
      hubR,
      Paint()
        ..color = palette.propInk
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      center,
      hubR * 0.62,
      Paint()
        ..color = palette.propInk
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
    // Hub X cross
    final arm = hubR * 0.38;
    final hubStroke = Paint()
      ..color = palette.propInk
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx - arm, center.dy - arm),
      Offset(center.dx + arm, center.dy + arm),
      hubStroke,
    );
    canvas.drawLine(
      Offset(center.dx + arm, center.dy - arm),
      Offset(center.dx - arm, center.dy + arm),
      hubStroke,
    );

    // Fixed Top Mustard Pointer
    final pointerY = center.dy - outerR - 6;
    final pointer = Path()
      ..moveTo(center.dx - 13, pointerY)
      ..lineTo(center.dx + 13, pointerY)
      ..lineTo(center.dx, pointerY + 26)
      ..close();

    canvas.save();
    canvas.translate(2, 2);
    canvas.drawPath(pointer, Paint()..color = palette.shadow);
    canvas.restore();

    canvas.drawPath(pointer, Paint()..color = palette.primary);
    canvas.drawPath(
      pointer,
      Paint()
        ..color = palette.propInk
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_RouletteWheelPainter old) =>
      old.angle != angle ||
      old.slices != slices ||
      old.palette.id != palette.id;
}

Color _resolveSliceColor(String key, PreviaPalette p) {
  switch (key) {
    case 'mustard':
      return p.primary;
    case 'crimson':
      return p.danger;
    case 'slate':
      return p.slate;
    case 'green':
      return const Color(0xFF1E4D3B);
    case 'cream':
    default:
      return p.paperProp;
  }
}

Color _contrastInk(Color bg, PreviaPalette p) {
  return bg.computeLuminance() > 0.45 ? p.propInk : p.paperProp;
}
