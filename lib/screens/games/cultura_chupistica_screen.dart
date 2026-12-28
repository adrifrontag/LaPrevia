import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/default_decks.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class CulturaChupisticaScreen extends StatefulWidget {
  const CulturaChupisticaScreen({super.key});

  @override
  State<CulturaChupisticaScreen> createState() => _CulturaChupisticaScreenState();
}

class _CulturaChupisticaScreenState extends State<CulturaChupisticaScreen> {
  final math.Random _rand = math.Random();
  List<DeckPrompt> _queue = [];
  int _index = 0;
  int _streakCount = 0;
  bool _goLeft = false;
  String? _twist;

  @override
  void initState() {
    super.initState();
    _buildQueue();
  }

  void _buildQueue() {
    final state = context.read<AppState>();
    final intensity = state.activeTable?.intensity ?? TableIntensity.normal;
    final all = state.decks.culturaTopics;

    final filtered = all.where((t) {
      if (intensity == TableIntensity.soft) return t.intensity == TableIntensity.soft;
      if (intensity == TableIntensity.normal) {
        return t.intensity == TableIntensity.soft ||
            t.intensity == TableIntensity.normal;
      }
      return true;
    }).toList();

    _queue = (filtered.isEmpty ? [...all] : filtered)..shuffle(_rand);
    _index = 0;
    _streakCount = 0;
    _pickTwist();
    _syncOnlineState();
  }

  void _syncOnlineState() {
    final state = context.read<AppState>();
    final table = state.activeTable;
    if (table != null && table.mode == TableMode.online && _queue.isNotEmpty) {
      state.updateGameState({
        'topic': _queue[_index].text,
        'streak': _streakCount,
        'twist': _twist,
        'goLeft': _goLeft,
      });
    }
  }

  void _pickTwist() {
    if (_rand.nextDouble() < 0.30) {
      _twist = DefaultDecksData
          .culturaTwists[_rand.nextInt(DefaultDecksData.culturaTwists.length)];
      if (_twist == 'GIRO: AL REVÉS') {
        _goLeft = true;
      }
    } else {
      _twist = null;
    }
  }

  void _advanceTopic() {
    setState(() {
      if (_index + 1 >= _queue.length) {
        _queue.shuffle(_rand);
        _index = 0;
      } else {
        _index++;
      }
      _streakCount = 0;
      _pickTwist();
    });
  }

  Future<void> _nextTurn({required bool failed}) async {
    final state = context.read<AppState>();
    final table = state.activeTable;
    final currentPlayer = table?.activePlayer;

    if (currentPlayer != null) {
      if (failed) {
        await state.addPlayerDrink(currentPlayer.id, 2);
        SoundService.instance.play(PreviaSfx.buzzer);
        state.showToast('${currentPlayer.nickname} +2 tragos · Nuevo tema', isError: true);
      } else {
        await state.addPlayerScore(currentPlayer.id, 1);
        SoundService.instance.play(PreviaSfx.turnBell);
      }
      await state.advanceTurn(reverse: _goLeft);
    }

    if (failed) {
      _advanceTopic();
      _syncOnlineState();
    } else {
      setState(() => _streakCount++);
      _syncOnlineState();
    }
  }

  Future<void> _openAddTopicModal() async {
    final topicCtrl = TextEditingController();
    final state = context.read<AppState>();
    TableIntensity intensity =
        state.activeTable?.intensity ?? TableIntensity.normal;

    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final p = PreviaThemeScope.of(ctx);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const StarTitle(text: 'AGREGAR TEMA', fontSize: 22),
                const SizedBox(height: 12),
                TactileInput(
                  label: 'NUEVA CATEGORÍA',
                  controller: topicCtrl,
                  hintText: 'Ej. Canciones de cumbia boliviana',
                  maxLength: 70,
                ),
                const SizedBox(height: 12),
                Text(
                  'INTENSIDAD',
                  style: PreviaTypography.display(p.cardText, size: 13.5),
                ),
                const SizedBox(height: 5),
                TactileSegmented<TableIntensity>(
                  options: const [
                    (value: TableIntensity.soft, label: 'SUAVE'),
                    (value: TableIntensity.normal, label: 'NORMAL'),
                    (value: TableIntensity.spicy, label: 'PICANTE'),
                  ],
                  selected: intensity,
                  onSelected: (v) => setModalState(() => intensity = v),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: 'CANCELAR',
                        variant: TactileVariant.secondary,
                        height: 44,
                        fontSize: 15,
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton(
                        label: 'GUARDAR',
                        variant: TactileVariant.primary,
                        height: 44,
                        fontSize: 15,
                        onPressed: () async {
                          final text = topicCtrl.text.trim();
                          if (text.isEmpty) return;
                          await state.addCulturaTopic(text, intensity);
                          if (mounted) {
                            setState(() {
                              _queue.insert(
                                _index,
                                DeckPrompt(
                                  id: 'local_now',
                                  text: text,
                                  intensity: intensity,
                                  isCustom: true,
                                ),
                              );
                              _streakCount = 0;
                            });
                          }
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
    topicCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    final playerName = table?.activePlayer.nickname.toUpperCase() ?? 'MESA';
    if (table != null && table.mode == TableMode.online) {
      final gs = table.gameState;
      final remoteStreak = gs['streak'] as int?;
      final remoteTwist = gs['twist'] as String?;
      final remoteGoLeft = gs['goLeft'] as bool?;
      if (remoteStreak != null) _streakCount = remoteStreak;
      if (gs.containsKey('twist')) _twist = remoteTwist;
      if (remoteGoLeft != null) _goLeft = remoteGoLeft;
    }
    final remoteTopicText = (table?.mode == TableMode.online)
        ? (table?.gameState['topic'] as String?)
        : null;
    final topic = remoteTopicText != null
        ? DeckPrompt(
            id: 'online',
            text: remoteTopicText,
            intensity: table?.intensity ?? TableIntensity.normal,
          )
        : (_queue.isNotEmpty ? _queue[_index] : null);

    return Column(
      children: [
        PreviaTopBar(
          title: 'CULTURA CHUPÍSTICA',
          onBack: state.exitActiveGame,
          trailing: GestureDetector(
            onTap: () {
              SoundService.instance.play(PreviaSfx.tap);
              _openAddTopicModal();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.cardAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border, width: 2),
              ),
              child: Text(
                '+ TEMA',
                style: PreviaTypography.display(p.cardText, size: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: Column(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    StampBadge(
                      label: 'TURNO: $playerName',
                      backgroundColor: p.card,
                      textColor: p.cardText,
                      fontSize: 13.5,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    ),
                    GestureDetector(
                      onTap: () {
                        SoundService.instance.play(PreviaSfx.tap);
                        setState(() => _goLeft = !_goLeft);
                      },
                      child: StampBadge(
                        label: _goLeft ? '← POR IZQUIERDA' : 'POR DERECHA →',
                        backgroundColor: p.primary,
                        textColor: p.primaryInk,
                        fontSize: 12.5,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Main Notched Coaster Card (same topic until someone fails)
                NotchedTicketCard(
                  doubleInnerLine: true,
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                  child: Column(
                    children: [
                      if (_twist != null) ...[
                        StampBadge(
                          label: _twist!,
                          backgroundColor: p.danger,
                          textColor: p.dangerInk,
                          fontSize: 12.5,
                        ),
                        const SizedBox(height: 16),
                      ] else
                        const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 118),
                        child: Center(
                          child: Text(
                            (topic?.text ?? 'Cargando tema...').toUpperCase(),
                            textAlign: TextAlign.center,
                            style: PreviaTypography.display(
                              p.cardText,
                              size: 31,
                              height: 1.04,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        height: 1.5,
                        color: p.border.withValues(alpha: 0.25),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'RESPUESTAS: $_streakCount',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PreviaTypography.mono(p.mutedText, size: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              SoundService.instance.play(PreviaSfx.tap);
                              _advanceTopic();
                            },
                            child: Text(
                              'CAMBIAR TEMA',
                              style: PreviaTypography.display(p.primary, size: 13.5)
                                  .copyWith(decoration: TextDecoration.underline),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
                Text(
                  'Todos dicen algo del mismo tema por turnos hasta que alguien no pueda o tarde mucho.',
                  textAlign: TextAlign.center,
                  style: PreviaTypography.body(
                    p.onBackground.withValues(alpha: 0.9),
                    size: 12.5,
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
                      'TURNO DE $playerName · Solo él/ella pasa o marca si perdió',
                      textAlign: TextAlign.center,
                      style: PreviaTypography.display(p.cardText, size: 14),
                    ),
                  )
                else ...[
                  TactileButton(
                    label: 'LISTO · SIGUIENTE',
                    variant: TactileVariant.primary,
                    height: 52,
                    fontSize: 20,
                    onPressed: () => _nextTurn(failed: false),
                  ),
                  const SizedBox(height: 12),
                  TactileButton(
                    label: 'PERDIÓ · +2 TRAGOS',
                    variant: TactileVariant.danger,
                    height: 52,
                    fontSize: 20,
                    onPressed: () => _nextTurn(failed: true),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
