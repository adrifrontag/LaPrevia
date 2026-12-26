import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/default_decks.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/tactile_controls.dart';

class MiradasScreen extends StatefulWidget {
  const MiradasScreen({super.key});

  @override
  State<MiradasScreen> createState() => _MiradasScreenState();
}

class _MiradasScreenState extends State<MiradasScreen> {
  final math.Random _rand = math.Random();
  List<DeckPrompt> _deck = [];
  int _index = 0;
  bool _peeking = false;
  bool _revealedToAll = false;
  final Set<String> _drankToKnow = {};

  @override
  void initState() {
    super.initState();
    _buildDeck();
  }

  void _buildDeck() {
    final intensity = context.read<AppState>().activeTable?.intensity ?? TableIntensity.normal;
    const all = DefaultDecksData.miradasPrompts;
    final filtered = all.where((q) {
      if (intensity == TableIntensity.soft) return q.intensity == TableIntensity.soft;
      if (intensity == TableIntensity.normal) {
        return q.intensity == TableIntensity.soft || q.intensity == TableIntensity.normal;
      }
      return true;
    }).toList();
    _deck = (filtered.isEmpty ? [...all] : filtered)..shuffle(_rand);
    _index = 0;
  }

  Future<void> _togglePlayerDrank(Player player) async {
    final state = context.read<AppState>();
    final already = _drankToKnow.contains(player.id);
    setState(() {
      if (already) {
        _drankToKnow.remove(player.id);
      } else {
        _drankToKnow.add(player.id);
      }
    });
    SoundService.instance.play(PreviaSfx.tap);
    await state.addPlayerDrink(player.id, already ? -1 : 1);
  }

  Future<void> _nextQuestion() async {
    SoundService.instance.play(PreviaSfx.cardSlide);
    await context.read<AppState>().advanceTurn();
    setState(() {
      _peeking = false;
      _revealedToAll = false;
      _drankToKnow.clear();
      if (_index + 1 >= _deck.length) {
        _deck.shuffle(_rand);
        _index = 0;
      } else {
        _index++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    final players = table?.players ?? [];
    final activePlayer = table?.activePlayer;
    final prompt = _deck.isNotEmpty ? _deck[_index] : null;
    final isVisible = _peeking || _revealedToAll;

    return Column(
      children: [
        PreviaTopBar(
          title: 'MIRADAS',
          onBack: state.exitActiveGame,
          trailing: StampBadge(
            label: '${_index + 1}/${_deck.length}',
            backgroundColor: p.cardAlt,
            textColor: p.cardText,
            mono: true,
            fontSize: 12.5,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            child: Column(
              children: [
                StampBadge(
                  label: 'TURNO: ${(activePlayer?.nickname ?? 'MESA').toUpperCase()}',
                  backgroundColor: p.card,
                  textColor: p.cardText,
                  fontSize: 13.5,
                ),
                const SizedBox(height: 12),

                NotchedTicketCard(
                  doubleInnerLine: true,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Column(
                    children: [
                      StampBadge(
                        label: (prompt?.intensity ?? TableIntensity.normal).label,
                        backgroundColor: prompt?.intensity == TableIntensity.spicy
                            ? p.danger
                            : p.primary,
                        textColor: prompt?.intensity == TableIntensity.spicy
                            ? p.dangerInk
                            : p.primaryInk,
                        fontSize: 11,
                      ),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTapDown: (_) {
                          if (!_revealedToAll) {
                            SoundService.instance.play(PreviaSfx.cardSlide);
                            setState(() => _peeking = true);
                          }
                        },
                        onTapUp: (_) {
                          if (!_revealedToAll) setState(() => _peeking = false);
                        },
                        onTapCancel: () {
                          if (!_revealedToAll) setState(() => _peeking = false);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 110),
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 138),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isVisible ? p.inputBg : p.cardAlt,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.border, width: 2.2),
                          ),
                          child: Center(
                            child: isVisible
                                ? Text(
                                    prompt?.text ?? '',
                                    textAlign: TextAlign.center,
                                    style: PreviaTypography.display(
                                      p.cardText,
                                      size: 25,
                                      height: 1.12,
                                    ),
                                  )
                                : Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.visibility_rounded,
                                        size: 36,
                                        color: p.cardText,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'MANTÉN PULSADO PARA\nLEER EN SECRETO',
                                        textAlign: TextAlign.center,
                                        style: PreviaTypography.display(
                                          p.cardText,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _revealedToAll
                            ? 'Pregunta revelada para quienes tomaron.'
                            : '1. Lee en secreto · 2. Mira a alguien · 3. Si quieren saber, ¡toman!',
                        textAlign: TextAlign.center,
                        style: PreviaTypography.body(p.mutedText, size: 12.2),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                if (players.isNotEmpty)
                  TactileCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '¿QUIÉNES TOMARON PARA SABER? (+1 TRAGO)',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.display(p.cardText, size: 15.5),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: players.map((pl) {
                            final drank = _drankToKnow.contains(pl.id);
                            return GestureDetector(
                              onTap: () => _togglePlayerDrank(pl),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 100),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: drank ? p.primary : p.cardAlt,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: p.border, width: 2),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AvatarCoaster(avatarId: pl.avatarId, size: 24),
                                    const SizedBox(width: 6),
                                    Text(
                                      pl.nickname,
                                      style: PreviaTypography.body(
                                        drank ? p.primaryInk : p.cardText,
                                        size: 13,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    if (drank) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 15,
                                        color: p.primaryInk,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 14),

                if (!_revealedToAll) ...[
                  TactileButton(
                    label: 'REVELAR PREGUNTA',
                    variant: TactileVariant.secondary,
                    height: 46,
                    fontSize: 17,
                    onPressed: () {
                      SoundService.instance.play(PreviaSfx.turnBell);
                      setState(() => _revealedToAll = true);
                    },
                  ),
                  const SizedBox(height: 10),
                ],

                TactileButton(
                  label: 'SIGUIENTE PREGUNTA',
                  variant: TactileVariant.primary,
                  height: 52,
                  fontSize: 20,
                  onPressed: _nextQuestion,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
