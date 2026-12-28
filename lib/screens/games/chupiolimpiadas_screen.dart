import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class ChupiolimpiadasScreen extends StatefulWidget {
  const ChupiolimpiadasScreen({super.key});

  @override
  State<ChupiolimpiadasScreen> createState() => _ChupiolimpiadasScreenState();
}

class _ChupiolimpiadasScreenState extends State<ChupiolimpiadasScreen>
    with SingleTickerProviderStateMixin {
  final math.Random _rand = math.Random();
  final _nameCtrl = TextEditingController();
  late final AnimationController _rollCtrl;

  int _die1 = 3;
  int _die2 = 4;
  int _preview1 = 1;
  int _preview2 = 6;
  bool _hasRolled = false;
  bool _showSetup = false;
  int _lastRemoteSeq = 0;
  String? _activeLaw;
  String? _activeBrotherNote;

  static const Map<int, ({String title, String detail, String colorKey})> _rules = {
    2: (
      title: 'SOLO',
      detail: 'Te toca tomar a ti solo.',
      colorKey: 'crimson',
    ),
    3: (
      title: 'IZQUIERDA',
      detail: 'Toma el jugador sentado a tu izquierda.',
      colorKey: 'slate',
    ),
    4: (
      title: 'DERECHA',
      detail: 'Toma el jugador sentado a tu derecha.',
      colorKey: 'slate',
    ),
    5: (
      title: 'OBLIGAS',
      detail: 'Eliges a quien tú quieras de la mesa para que tome.',
      colorKey: 'mustard',
    ),
    6: (
      title: 'AUTOS CHOCADORES',
      detail:
          'Deben decir números: los que digan el mismo número al mismo tiempo toman; si no, el último número toma.',
      colorKey: 'crimson',
    ),
    7: (
      title: 'PREGUNTAS',
      detail:
          'Haces preguntas y al que le preguntes debe preguntar a otro, no responder. Si tarda o se pone nervioso, toma.',
      colorKey: 'mustard',
    ),
    8: (
      title: 'CULTURA CHUPÍSTICA',
      detail: 'Ronda rápida de Cultura Chupística: quien repita o se quede en blanco toma.',
      colorKey: 'green',
    ),
    9: (
      title: 'YO NUNCA',
      detail: 'Lanza un "Yo nunca": quienes sí lo hayan hecho toman.',
      colorKey: 'slate',
    ),
    10: (
      title: 'LEY',
      detail: 'Si te toca debes poner una ley para la mesa; quien no la cumpla toma.',
      colorKey: 'mustard',
    ),
    11: (
      title: 'HERMANOS',
      detail: 'Eliges a alguien para que tome cada vez que tú tomes.',
      colorKey: 'green',
    ),
    12: (
      title: 'SHOT',
      detail: '¡Directo un shot! Nada de sorbos suaves.',
      colorKey: 'crimson',
    ),
  };

  @override
  void initState() {
    super.initState();
    _rollCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..addListener(() {
        if (_rollCtrl.value > 0.05 && _rollCtrl.value < 0.80) {
          _preview1 = _rand.nextInt(6) + 1;
          _preview2 = _rand.nextInt(6) + 1;
        }
      });

    final table = context.read<AppState>().activeTable;
    if (table != null && table.mode == TableMode.local && table.players.length < 2) {
      _showSetup = true;
    }
  }

  @override
  void dispose() {
    _rollCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  int get _sum => _die1 + _die2;

  Future<void> _addQuickPlayer() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final state = context.read<AppState>();
    final nextAvatar = AvatarId.values[
      (state.activeTable?.players.length ?? 0) % AvatarId.values.length
    ];
    final err = await state.addLocalPlayer(nickname: name, avatarId: nextAvatar);
    if (err != null) {
      state.showToast(err, isError: true);
    } else {
      _nameCtrl.clear();
      SoundService.instance.play(PreviaSfx.tap);
    }
  }

  Future<void> _rollDice() async {
    if (_rollCtrl.isAnimating) return;
    final state = context.read<AppState>();
    final table = state.activeTable;
    final next1 = _rand.nextInt(6) + 1;
    final next2 = _rand.nextInt(6) + 1;
    final nextSeq = ((table?.gameState['rollSeq'] as int?) ?? 0) + 1;

    setState(() {
      _hasRolled = true;
      _die1 = next1;
      _die2 = next2;
      _lastRemoteSeq = nextSeq;
    });

    SoundService.instance.play(PreviaSfx.diceLand);

    if (table != null && table.mode == TableMode.online) {
      await state.updateGameState({
        'die1': next1,
        'die2': next2,
        'hasRolled': true,
        'rollSeq': nextSeq,
      });
    }

    await _rollCtrl.forward(from: 0);
    if (!mounted) return;
    setState(() {});

    if (table != null && table.trackDrinks && table.players.isNotEmpty) {
      final players = table.players;
      final idx = players.indexWhere((pl) => pl.id == table.activePlayer.id);
      final curIdx = idx < 0 ? 0 : idx;

      if (_sum == 2 || _sum == 12) {
        await state.addPlayerDrink(players[curIdx].id, _sum == 12 ? 2 : 1);
        SoundService.instance.play(_sum == 12 ? PreviaSfx.buzzer : PreviaSfx.turnBell);
      } else if (_sum == 3 && players.length > 1) {
        // 3: Izquierda
        final left = players[(curIdx - 1 + players.length) % players.length];
        await state.addPlayerDrink(left.id, 1);
        SoundService.instance.play(PreviaSfx.turnBell);
      } else if (_sum == 4 && players.length > 1) {
        // 4: Derecha
        final right = players[(curIdx + 1) % players.length];
        await state.addPlayerDrink(right.id, 1);
        SoundService.instance.play(PreviaSfx.turnBell);
      }
    }
  }

  Future<void> _nextTurn() async {
    final state = context.read<AppState>();
    if (state.activeTable?.mode == TableMode.online) {
      await state.updateGameState({'hasRolled': false});
    }
    await state.advanceTurn();
    SoundService.instance.play(PreviaSfx.turnBell);
    setState(() {
      _hasRolled = false;
    });
  }

  Future<void> _setLawDialog() async {
    final ctrl = TextEditingController(text: _activeLaw ?? '');
    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StarTitle(text: 'LEY DE LA MESA', fontSize: 22),
          const SizedBox(height: 10),
          TactileInput(
            label: 'ESCRIBE LA LEY',
            controller: ctrl,
            hintText: 'Ej. Nadie puede decir nombres propios',
            maxLength: 80,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  label: 'BORRAR',
                  variant: TactileVariant.secondary,
                  height: 42,
                  fontSize: 15,
                  onPressed: () {
                    setState(() => _activeLaw = null);
                    Navigator.of(ctx).pop();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TactileButton(
                  label: 'ACTIVAR LEY',
                  variant: TactileVariant.primary,
                  height: 42,
                  fontSize: 15,
                  onPressed: () {
                    final v = ctrl.text.trim();
                    setState(() => _activeLaw = v.isEmpty ? null : v);
                    Navigator.of(ctx).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _setBrotherDialog(List<Player> players, Player? activePlayer) async {
    if (players.length < 2) {
      final ctrl = TextEditingController(text: _activeBrotherNote ?? '');
      await showPrintedSheetDialog<void>(
        context,
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StarTitle(text: 'ELEGIR HERMANO', fontSize: 22),
            const SizedBox(height: 10),
            TactileInput(
              label: 'PAREJA DE HERMANOS',
              controller: ctrl,
              hintText: 'Ej. Juan y Carla',
              maxLength: 50,
            ),
            const SizedBox(height: 14),
            TactileButton(
              label: 'GUARDAR',
              variant: TactileVariant.primary,
              height: 42,
              fontSize: 15,
              onPressed: () {
                final v = ctrl.text.trim();
                setState(() => _activeBrotherNote = v.isEmpty ? null : v);
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      );
      ctrl.dispose();
      return;
    }

    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const StarTitle(text: 'ELIGE TU HERMANO', fontSize: 22),
          const SizedBox(height: 8),
          ...players
              .where((pl) => pl.id != activePlayer?.id)
              .map(
                (pl) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TactileButton(
                    label: pl.nickname.toUpperCase(),
                    variant: TactileVariant.secondary,
                    height: 42,
                    fontSize: 15,
                    onPressed: () {
                      setState(() {
                        _activeBrotherNote =
                            '${activePlayer?.nickname ?? 'Turno'} ↔ ${pl.nickname}';
                      });
                      Navigator.of(ctx).pop();
                    },
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Color _ruleColor(String key, PreviaPalette p) {
    switch (key) {
      case 'crimson':
        return p.danger;
      case 'mustard':
        return p.primary;
      case 'green':
        return p.success;
      default:
        return p.cardAlt;
    }
  }

  Color _ruleTextColor(String key, PreviaPalette p) {
    switch (key) {
      case 'crimson':
        return p.dangerInk;
      case 'mustard':
        return p.primaryInk;
      case 'green':
        return p.successInk;
      default:
        return p.cardText;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final state = context.watch<AppState>();
    final table = state.activeTable;
    final players = table?.players ?? [];
    final activePlayer = table?.activePlayer;

    if (table != null && table.mode == TableMode.online) {
      final gs = table.gameState;
      final r1 = gs['die1'] as int?;
      final r2 = gs['die2'] as int?;
      final rolled = gs['hasRolled'] as bool?;
      final seq = (gs['rollSeq'] as int?) ?? 0;
      if (seq != _lastRemoteSeq && r1 != null && r2 != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            _lastRemoteSeq = seq;
            _die1 = r1;
            _die2 = r2;
            _hasRolled = rolled ?? true;
          });
          _rollCtrl.forward(from: 0);
        });
      } else if (rolled != null && rolled != _hasRolled && !_rollCtrl.isAnimating) {
        _hasRolled = rolled;
      }
    }

    final rule = _rules[_sum]!;

    String extraTarget = '';
    if (_hasRolled && players.length > 1 && activePlayer != null) {
      final idx = players.indexWhere((pl) => pl.id == activePlayer.id);
      final curIdx = idx < 0 ? 0 : idx;
      if (_sum == 2) {
        extraTarget = 'Toma solo: ${players[curIdx].nickname}';
      } else if (_sum == 3) {
        extraTarget =
            'Izquierda · Toma: ${players[(curIdx - 1 + players.length) % players.length].nickname}';
      } else if (_sum == 4) {
        extraTarget = 'Derecha · Toma: ${players[(curIdx + 1) % players.length].nickname}';
      } else if (_sum == 12) {
        extraTarget = '¡Shot para ${players[curIdx].nickname}!';
      }
    }

    return Column(
      children: [
        PreviaTopBar(
          title: 'CHUPIOLIMPIADAS',
          onBack: state.exitActiveGame,
          trailing: GestureDetector(
            onTap: () {
              SoundService.instance.play(PreviaSfx.tap);
              setState(() => _showSetup = !_showSetup);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _showSetup ? p.primary : p.cardAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border, width: 2),
              ),
              child: Text(
                'JUGADORES (${players.length})',
                style: PreviaTypography.display(
                  _showSetup ? p.primaryInk : p.cardText,
                  size: 13,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
            child: Column(
              children: [
                if (_showSetup) ...[
                  TactileCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'NOMBRES DE LA MESA (EN ORDEN)',
                          style: PreviaTypography.display(p.cardText, size: 17),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Agrégalos en el orden en que están sentados para calcular Izquierda y Derecha.',
                          style: PreviaTypography.body(p.mutedText, size: 12),
                        ),
                        const SizedBox(height: 10),
                        if (table != null && table.mode == TableMode.online)
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: p.cardAlt,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: p.border, width: 1.5),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: p.paperProp,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: p.border, width: 1.4),
                                  ),
                                  child: QrImageView(
                                    data: 'https://laprevia.app/?mesa=${table.code}',
                                    version: QrVersions.auto,
                                    size: 68,
                                    backgroundColor: p.paperProp,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        'CÓDIGO: ${table.code}',
                                        style: PreviaTypography.mono(p.primary, size: 18, letterSpacing: 2),
                                      ),
                                      const SizedBox(height: 6),
                                      TactileButton(
                                        label: 'COPIAR CÓDIGO',
                                        variant: TactileVariant.secondary,
                                        height: 36,
                                        fontSize: 13,
                                        onPressed: () async {
                                          await Clipboard.setData(ClipboardData(text: table.code));
                                          SoundService.instance.play(PreviaSfx.tap);
                                          state.showToast('Código ${table.code} copiado');
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TactileInput(
                                  label: 'NUEVO JUGADOR',
                                  controller: _nameCtrl,
                                  hintText: 'Ej. Lucas',
                                  maxLength: 18,
                                  textCapitalization: TextCapitalization.words,
                                  onSubmitted: (_) => _addQuickPlayer(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Padding(
                                padding: const EdgeInsets.only(top: 20),
                                child: TactileButton(
                                  label: 'AGREGAR',
                                  variant: TactileVariant.primary,
                                  expand: false,
                                  height: 44,
                                  fontSize: 15,
                                  onPressed: _addQuickPlayer,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: players.map((pl) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: p.cardAlt,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: p.border, width: 1.6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AvatarCoaster(avatarId: pl.avatarId, size: 22),
                                  const SizedBox(width: 5),
                                  Text(
                                    pl.nickname,
                                    style: PreviaTypography.body(
                                      p.cardText,
                                      size: 12.5,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                if (!_hasRolled)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: p.cardAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border, width: 1.8),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text(
                          '1. Tira 2 dados',
                          style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                        ),
                        Text(
                          '• 2. La suma (2–12) manda el reto',
                          style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                        ),
                        Text(
                          '• 3. Pasa el turno',
                          style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),

                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    StampBadge(
                      label: 'TURNO: ${(activePlayer?.nickname ?? 'MESA').toUpperCase()}',
                      backgroundColor: p.card,
                      textColor: p.cardText,
                      fontSize: 13.5,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    ),
                    if (_activeLaw != null)
                      GestureDetector(
                        onTap: _setLawDialog,
                        child: StampBadge(
                          label: 'LEY: ${_activeLaw!.toUpperCase()}',
                          backgroundColor: p.primary,
                          textColor: p.primaryInk,
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        ),
                      ),
                    if (_activeBrotherNote != null)
                      GestureDetector(
                        onTap: () => _setBrotherDialog(players, activePlayer),
                        child: StampBadge(
                          label: 'HERMANOS: ${_activeBrotherNote!.toUpperCase()}',
                          backgroundColor: p.success,
                          textColor: p.successInk,
                          fontSize: 12,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // Two-dice 3D tumble tray
                TactileCard(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 150,
                        child: Center(
                          child: RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _rollCtrl,
                              builder: (context, _) {
                                final t = _rollCtrl.value;
                                final active = _rollCtrl.isAnimating;
                                final showSpin = active && t < 0.76;
                                final f1 = showSpin ? _preview1 : _die1;
                                final f2 = showSpin ? _preview2 : _die2;

                                Widget buildDie(int value, double dir, double phaseShift) {
                                  final localT = active
                                      ? ((t - phaseShift).clamp(0.0, 1.0) / (1.0 - phaseShift))
                                      : 1.0;
                                  double lift = 0.0;
                                  if (active) {
                                    if (localT < 0.52) {
                                      lift = math.sin((localT / 0.52) * math.pi) * 44.0;
                                    } else if (localT < 0.78) {
                                      lift = math.sin(((localT - 0.52) / 0.26) * math.pi) * 16.0;
                                    } else {
                                      lift = math.sin(((localT - 0.78) / 0.22) * math.pi) * 4.5;
                                    }
                                  }
                                  final settle = active
                                      ? Curves.easeOutCubic.transform((1.0 - localT).clamp(0.0, 1.0))
                                      : 0.0;
                                  final dx = active
                                      ? math.sin(localT * math.pi * 1.6) * 16.0 * settle * dir
                                      : 0.0;
                                  final rotX = active ? localT * math.pi * 3.8 * settle : 0.0;
                                  final rotY = active ? localT * math.pi * 3.0 * settle * dir : 0.0;
                                  final rotZ = active
                                      ? math.sin(localT * math.pi * 3.2) * 0.5 * settle * dir
                                      : 0.0;
                                  final scale = 1.0 + (lift / 44.0) * 0.14;

                                  final transform = Matrix4.identity()
                                    ..setEntry(3, 2, 0.0022)
                                    ..rotateX(rotX)
                                    ..rotateY(rotY)
                                    ..rotateZ(rotZ);

                                  return Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Transform.translate(
                                        offset: Offset(dx, -lift),
                                        child: Transform.scale(
                                          scale: scale,
                                          child: Transform(
                                            alignment: Alignment.center,
                                            transform: transform,
                                            child: Container(
                                              width: 94,
                                              height: 94,
                                              decoration: BoxDecoration(
                                                color: p.paperProp,
                                                borderRadius: BorderRadius.circular(16),
                                                border: Border.all(
                                                  color: p.border,
                                                  width: 3.2,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: p.shadow,
                                                    offset: Offset(4, 4 + lift * 0.12),
                                                  ),
                                                ],
                                              ),
                                              child: CustomPaint(
                                                painter: _TwoDiePainter(
                                                  value: value,
                                                  pipColor: p.propInk,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        width: (78 - lift * 0.5).clamp(44.0, 78.0),
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: p.shadow.withValues(
                                            alpha: (0.32 - lift * 0.004).clamp(0.12, 0.32),
                                          ),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                    ],
                                  );
                                }

                                return Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    buildDie(f1, -1.0, 0.0),
                                    const SizedBox(width: 20),
                                    buildDie(f2, 1.0, 0.05),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_hasRolled && !_rollCtrl.isAnimating) ...[
                        StampBadge(
                          label: '$_sum · ${rule.title}',
                          backgroundColor: _ruleColor(rule.colorKey, p),
                          textColor: _ruleTextColor(rule.colorKey, p),
                          fontSize: 19,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        ),
                        const SizedBox(height: 8),
                        if (extraTarget.isNotEmpty) ...[
                          Text(
                            extraTarget,
                            textAlign: TextAlign.center,
                            style: PreviaTypography.display(p.primary, size: 17),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          rule.detail,
                          textAlign: TextAlign.center,
                          style: PreviaTypography.body(
                            p.cardText,
                            size: 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                        if (_sum == 10) ...[
                          const SizedBox(height: 10),
                          TactileButton(
                            label: 'ANOTAR LEY EN MESA',
                            variant: TactileVariant.secondary,
                            height: 40,
                            fontSize: 14,
                            onPressed: _setLawDialog,
                          ),
                        ] else if (_sum == 11) ...[
                          const SizedBox(height: 10),
                          TactileButton(
                            label: 'ELEGIR HERMANO',
                            variant: TactileVariant.secondary,
                            height: 40,
                            fontSize: 14,
                            onPressed: () => _setBrotherDialog(players, activePlayer),
                          ),
                        ],
                      ] else
                        Text(
                          'Toca TIRAR 2 DADOS para empezar la prueba (2 al 12).',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.body(p.mutedText, size: 13.5),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                if (!state.isMyTurn)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.cardAlt,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border, width: 2),
                    ),
                    child: Text(
                      'TURNO DE ${(activePlayer?.nickname ?? 'OTRO').toUpperCase()} · Solo él/ella puede tirar',
                      textAlign: TextAlign.center,
                      style: PreviaTypography.display(p.cardText, size: 14),
                    ),
                  )
                else if (_hasRolled && !_rollCtrl.isAnimating) ...[
                  TactileButton(
                    label: 'SIGUIENTE TURNO',
                    variant: TactileVariant.primary,
                    height: 52,
                    fontSize: 20,
                    onPressed: _nextTurn,
                  ),
                  const SizedBox(height: 8),
                  TactileButton(
                    label: 'VOLVER A TIRAR',
                    variant: TactileVariant.secondary,
                    height: 44,
                    fontSize: 16,
                    onPressed: _rollDice,
                  ),
                ] else
                  TactileButton(
                    label: _rollCtrl.isAnimating ? 'TIRANDO...' : 'TIRAR 2 DADOS',
                    variant: TactileVariant.primary,
                    height: 52,
                    fontSize: 21,
                    disabled: _rollCtrl.isAnimating,
                    onPressed: _rollDice,
                  ),

                const SizedBox(height: 14),

                // Rules table (2 - 12)
                NotchedTicketCard(
                  notchRadius: 8,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    children: [
                      Text(
                        'TABLA CHUPIOLIMPIADAS (2–12)',
                        style: PreviaTypography.display(p.cardText, size: 16),
                      ),
                      const SizedBox(height: 8),
                      ..._rules.entries.map((e) {
                        final active = _hasRolled && _sum == e.key;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? p.primary.withValues(alpha: 0.25) : p.cardAlt,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: active ? p.primary : p.border,
                              width: active ? 2.2 : 1.3,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 26,
                                child: Text(
                                  '${e.key}',
                                  style: PreviaTypography.mono(p.cardText, size: 15),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      e.value.title,
                                      style: PreviaTypography.display(p.cardText, size: 14),
                                    ),
                                    Text(
                                      e.value.detail,
                                      style: PreviaTypography.body(p.mutedText, size: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TwoDiePainter extends CustomPainter {
  _TwoDiePainter({required this.value, required this.pipColor});
  final int value;
  final Color pipColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = pipColor;
    final r = size.width * 0.092;
    final c = size.width * 0.5;
    final lo = size.width * 0.24;
    final hi = size.width * 0.76;

    final spots = <Offset>[];
    switch (value) {
      case 1:
        spots.add(Offset(c, c));
        break;
      case 2:
        spots.addAll([Offset(lo, hi), Offset(hi, lo)]);
        break;
      case 3:
        spots.addAll([Offset(lo, hi), Offset(c, c), Offset(hi, lo)]);
        break;
      case 4:
        spots.addAll([Offset(lo, lo), Offset(hi, lo), Offset(lo, hi), Offset(hi, hi)]);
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
  bool shouldRepaint(_TwoDiePainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.pipColor != pipColor;
}
