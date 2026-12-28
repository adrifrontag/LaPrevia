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
import '../../widgets/tactile_controls.dart';

class ToddysScreen extends StatefulWidget {
  const ToddysScreen({super.key});

  @override
  State<ToddysScreen> createState() => _ToddysScreenState();
}

class _ToddysScreenState extends State<ToddysScreen>
    with SingleTickerProviderStateMixin {
  final math.Random _rand = math.Random();
  final _nameCtrl = TextEditingController();
  late final AnimationController _rollCtrl;

  int _dieValue = 1;
  int _previewValue = 1;
  bool _hasRolled = false;
  bool _showSetup = false;
  int _lastRemoteSeq = 0;

  static const Map<int, ({String title, String detail, String colorKey})> _rules = {
    1: (title: 'TODOS', detail: 'Toda la mesa brinda y toma 1 trago.', colorKey: 'crimson'),
    2: (title: 'OBLIGAS', detail: 'Elige a cualquier amigo para que tome.', colorKey: 'mustard'),
    3: (title: 'DERECHA', detail: 'Toma quien está sentado a tu derecha.', colorKey: 'slate'),
    4: (title: 'IZQUIERDA', detail: 'Toma quien está sentado a tu izquierda.', colorKey: 'slate'),
    5: (title: 'SOLO', detail: 'Te toca tomar a ti solo.', colorKey: 'crimson'),
    6: (title: 'TE SALVAS', detail: '¡Suerte! Nadie toma este turno.', colorKey: 'green'),
  };

  @override
  void initState() {
    super.initState();
    _rollCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    )..addListener(() {
        if (_rollCtrl.value > 0.05 && _rollCtrl.value < 0.80) {
          _previewValue = _rand.nextInt(6) + 1;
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

  Future<void> _rollDie() async {
    if (_rollCtrl.isAnimating) return;
    final state = context.read<AppState>();
    final table = state.activeTable;
    final nextVal = _rand.nextInt(6) + 1;
    final nextSeq = ((table?.gameState['rollSeq'] as int?) ?? 0) + 1;

    setState(() {
      _hasRolled = true;
      _dieValue = nextVal;
      _lastRemoteSeq = nextSeq;
    });

    SoundService.instance.play(PreviaSfx.diceLand);

    if (table != null && table.mode == TableMode.online) {
      await state.updateGameState({
        'dieValue': nextVal,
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

      if (_dieValue == 1) {
        for (final pl in players) {
          await state.addPlayerDrink(pl.id, 1);
        }
        SoundService.instance.play(PreviaSfx.buzzer);
      } else if (_dieValue == 3 && players.length > 1) {
        final right = players[(curIdx + 1) % players.length];
        await state.addPlayerDrink(right.id, 1);
        SoundService.instance.play(PreviaSfx.turnBell);
      } else if (_dieValue == 4 && players.length > 1) {
        final left = players[(curIdx - 1 + players.length) % players.length];
        await state.addPlayerDrink(left.id, 1);
        SoundService.instance.play(PreviaSfx.turnBell);
      } else if (_dieValue == 5) {
        await state.addPlayerDrink(players[curIdx].id, 1);
        SoundService.instance.play(PreviaSfx.buzzer);
      } else if (_dieValue == 6) {
        SoundService.instance.play(PreviaSfx.wheelWin);
      } else {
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
    setState(() => _hasRolled = false);
    SoundService.instance.play(PreviaSfx.tap);
  }

  Color _ruleColor(String key, PreviaPalette p) {
    switch (key) {
      case 'crimson':
        return p.danger;
      case 'green':
        return p.success;
      case 'slate':
        return p.slate;
      default:
        return p.primary;
    }
  }

  Color _ruleTextColor(String key, PreviaPalette p) {
    switch (key) {
      case 'crimson':
        return p.dangerInk;
      case 'green':
        return p.successInk;
      case 'slate':
        return p.paperProp;
      default:
        return p.primaryInk;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    final players = table?.players ?? [];
    final activePlayer = table?.activePlayer;

    if (table != null && table.mode == TableMode.online) {
      final gs = table.gameState;
      final remoteDie = gs['dieValue'] as int?;
      final remoteRolled = gs['hasRolled'] as bool?;
      final remoteSeq = (gs['rollSeq'] as int?) ?? 0;
      if (remoteSeq != _lastRemoteSeq && remoteDie != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            _lastRemoteSeq = remoteSeq;
            _dieValue = remoteDie;
            _hasRolled = remoteRolled ?? true;
          });
          _rollCtrl.forward(from: 0);
        });
      } else if (remoteRolled != null && remoteRolled != _hasRolled && !_rollCtrl.isAnimating) {
        _hasRolled = remoteRolled;
      }
    }

    final rule = _rules[_dieValue]!;
    final customRuleText = (state.decks.toddysRules['$_dieValue'] ?? '').trim();

    // Compute neighbor names for 3 (Derecha) and 4 (Izquierda)
    String extraTarget = '';
    if (_hasRolled && players.length > 1 && activePlayer != null) {
      final idx = players.indexWhere((pl) => pl.id == activePlayer.id);
      final curIdx = idx < 0 ? 0 : idx;
      if (_dieValue == 3) {
        extraTarget = 'Toma: ${players[(curIdx + 1) % players.length].nickname}';
      } else if (_dieValue == 4) {
        extraTarget = 'Toma: ${players[(curIdx - 1 + players.length) % players.length].nickname}';
      } else if (_dieValue == 5) {
        extraTarget = 'Toma: ${players[curIdx].nickname}';
      }
    }

    return Column(
      children: [
        PreviaTopBar(
          title: 'TODDYS',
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
                          'Agrégalos en el orden en que están sentados para calcular Derecha e Izquierda.',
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
                          '1. Tira el dado',
                          style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                        ),
                        Text(
                          '• 2. Cumple la regla (1–6)',
                          style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                        ),
                        Text(
                          '• 3. Pasa el turno',
                          style: PreviaTypography.body(p.cardText, size: 12, weight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),

                StampBadge(
                  label: 'TURNO: ${(activePlayer?.nickname ?? 'MESA').toUpperCase()}',
                  backgroundColor: p.card,
                  textColor: p.cardText,
                  fontSize: 13.5,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                ),
                const SizedBox(height: 12),

                // Main Single-Die 3D Tumble Physics Tray
                TactileCard(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 154,
                        child: Center(
                          child: RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _rollCtrl,
                              builder: (context, _) {
                                final t = _rollCtrl.value;
                                final active = _rollCtrl.isAnimating;
                                double lift = 0.0;
                                if (active) {
                                  if (t < 0.52) {
                                    lift = math.sin((t / 0.52) * math.pi) * 48.0;
                                  } else if (t < 0.78) {
                                    lift = math.sin(((t - 0.52) / 0.26) * math.pi) * 18.0;
                                  } else {
                                    lift = math.sin(((t - 0.78) / 0.22) * math.pi) * 5.0;
                                  }
                                }
                                final settle = active
                                    ? Curves.easeOutCubic.transform((1.0 - t).clamp(0.0, 1.0))
                                    : 0.0;
                                final dx = active
                                    ? math.sin(t * math.pi * 1.5) * 24.0 * settle
                                    : 0.0;
                                final rotX = active ? t * math.pi * 4.0 * settle : 0.0;
                                final rotY = active ? t * math.pi * 3.0 * settle : 0.0;
                                final rotZ = active
                                    ? math.sin(t * math.pi * 3.5) * 0.55 * settle
                                    : 0.0;
                                final scale = 1.0 + (lift / 48.0) * 0.16;
                                final face = (active && t < 0.76)
                                    ? _previewValue
                                    : _dieValue;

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
                                            width: 108,
                                            height: 108,
                                            decoration: BoxDecoration(
                                              color: p.paperProp,
                                              borderRadius: BorderRadius.circular(18),
                                              border: Border.all(
                                                color: p.border,
                                                width: 3.4,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: p.shadow,
                                                  offset: Offset(4, 4 + lift * 0.12),
                                                ),
                                              ],
                                            ),
                                            child: CustomPaint(
                                              painter: _BigDiePainter(
                                                value: face,
                                                pipColor: p.propInk,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      width: (92 - lift * 0.6).clamp(52.0, 92.0),
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: p.shadow.withValues(
                                          alpha: (0.35 - lift * 0.004).clamp(0.12, 0.35),
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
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
                          label: '$_dieValue · ${rule.title}',
                          backgroundColor: _ruleColor(rule.colorKey, p),
                          textColor: _ruleTextColor(rule.colorKey, p),
                          fontSize: 19,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          extraTarget.isNotEmpty
                              ? extraTarget
                              : (customRuleText.isNotEmpty
                                  ? customRuleText
                                  : rule.detail),
                          textAlign: TextAlign.center,
                          style: PreviaTypography.body(
                            p.cardText,
                            size: 14.5,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ] else
                        Text(
                          'Toca TIRAR DADO para ver qué le toca a la mesa.',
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
                    onPressed: _rollDie,
                  ),
                ] else
                  TactileButton(
                    label: _rollCtrl.isAnimating ? 'TIRANDO...' : 'TIRAR DADO',
                    variant: TactileVariant.primary,
                    height: 52,
                    fontSize: 21,
                    disabled: _rollCtrl.isAnimating,
                    onPressed: _rollDie,
                  ),

                const SizedBox(height: 14),

                // Compact Rule Legend Card (1-6)
                NotchedTicketCard(
                  notchRadius: 8,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                    children: [
                      Text(
                        'TABLA DEL DADO',
                        style: PreviaTypography.display(p.cardText, size: 16),
                      ),
                      const SizedBox(height: 8),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 6,
                        childAspectRatio: 3.1,
                        children: _rules.entries.map((e) {
                          final active = _hasRolled && _dieValue == e.key;
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: active ? p.primary.withValues(alpha: 0.25) : p.cardAlt,
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                color: active ? p.primary : p.border,
                                width: active ? 2.2 : 1.4,
                              ),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  '${e.key}',
                                  style: PreviaTypography.mono(p.cardText, size: 16),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    e.value.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PreviaTypography.display(p.cardText, size: 14),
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
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BigDiePainter extends CustomPainter {
  _BigDiePainter({required this.value, required this.pipColor});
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
  bool shouldRepaint(_BigDiePainter old) => old.value != value;
}
