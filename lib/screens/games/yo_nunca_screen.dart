import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class YoNuncaScreen extends StatefulWidget {
  const YoNuncaScreen({super.key});

  @override
  State<YoNuncaScreen> createState() => _YoNuncaScreenState();
}

class _YoNuncaScreenState extends State<YoNuncaScreen> {
  final math.Random _rand = math.Random();
  List<DeckPrompt> _deck = [];
  int _index = 0;
  final Set<String> _drankThisRound = {};

  @override
  void initState() {
    super.initState();
    _buildDeck();
  }

  void _buildDeck() {
    final state = context.read<AppState>();
    final intensity = state.activeTable?.intensity ?? TableIntensity.normal;
    final all = state.decks.yoNuncaPrompts;

    final filtered = all.where((p) {
      if (intensity == TableIntensity.soft) return p.intensity == TableIntensity.soft;
      if (intensity == TableIntensity.normal) {
        return p.intensity == TableIntensity.soft ||
            p.intensity == TableIntensity.normal;
      }
      return true;
    }).toList();

    _deck = (filtered.isEmpty ? [...all] : filtered)..shuffle(_rand);
    _index = 0;
    _syncOnlinePrompt();
  }

  void _syncOnlinePrompt() {
    final state = context.read<AppState>();
    final table = state.activeTable;
    if (table != null && table.mode == TableMode.online && _deck.isNotEmpty) {
      state.updateGameState({'prompt': _deck[_index].text});
    }
  }

  Future<void> _togglePlayerDrank(Player player) async {
    final state = context.read<AppState>();
    final already = _drankThisRound.contains(player.id);
    setState(() {
      if (already) {
        _drankThisRound.remove(player.id);
      } else {
        _drankThisRound.add(player.id);
      }
    });
    SoundService.instance.play(PreviaSfx.tap);
    await state.addPlayerDrink(player.id, already ? -1 : 1);
  }

  void _nextPrompt() {
    SoundService.instance.play(PreviaSfx.cardSlide);
    setState(() {
      _drankThisRound.clear();
      if (_index + 1 >= _deck.length) {
        _deck.shuffle(_rand);
        _index = 0;
      } else {
        _index++;
      }
    });
    _syncOnlinePrompt();
  }

  Future<void> _openAddPromptModal() async {
    final ctrl = TextEditingController();
    final state = context.read<AppState>();
    TableIntensity intensity =
        state.activeTable?.intensity ?? TableIntensity.normal;

    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const StarTitle(text: 'AGREGAR FRASE', fontSize: 22),
                const SizedBox(height: 12),
                TactileInput(
                  label: 'YO NUNCA...',
                  controller: ctrl,
                  hintText: 'Ej. he mandado un mensaje al ex',
                  maxLength: 100,
                ),
                const SizedBox(height: 12),
                TactileSegmented<TableIntensity>(
                  options: const [
                    (value: TableIntensity.soft, label: 'SUAVE'),
                    (value: TableIntensity.normal, label: 'NORMAL'),
                    (value: TableIntensity.spicy, label: 'PICANTE'),
                  ],
                  selected: intensity,
                  onSelected: (v) => setModalState(() => intensity = v),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: 'CANCELAR',
                        variant: TactileVariant.secondary,
                        height: 42,
                        fontSize: 15,
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton(
                        label: 'AGREGAR',
                        variant: TactileVariant.primary,
                        height: 42,
                        fontSize: 15,
                        onPressed: () async {
                          final raw = ctrl.text.trim();
                          if (raw.isEmpty) return;
                          await state.addYoNuncaPrompt(raw, intensity);
                          final formatted = raw.toLowerCase().startsWith('yo nunca')
                              ? raw
                              : 'Yo nunca $raw';
                          if (mounted) {
                            setState(() {
                              _deck.insert(
                                _index,
                                DeckPrompt(
                                  id: 'yn_now',
                                  text: formatted,
                                  intensity: intensity,
                                  isCustom: true,
                                ),
                              );
                              _drankThisRound.clear();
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
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    final players = table?.players ?? [];
    final remotePromptText = (table?.mode == TableMode.online)
        ? (table?.gameState['prompt'] as String?)
        : null;
    final prompt = remotePromptText != null
        ? DeckPrompt(
            id: 'online',
            text: remotePromptText,
            intensity: table?.intensity ?? TableIntensity.normal,
          )
        : (_deck.isNotEmpty ? _deck[_index] : null);

    return Column(
      children: [
        PreviaTopBar(
          title: 'YO NUNCA',
          onBack: state.exitActiveGame,
          trailing: GestureDetector(
            onTap: () {
              SoundService.instance.play(PreviaSfx.tap);
              _openAddPromptModal();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: p.cardAlt,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.border, width: 2),
              ),
              child: Text(
                '+ FRASE',
                style: PreviaTypography.display(p.cardText, size: 14),
              ),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            child: Column(
              children: [
                // Stacked Coaster Deck Look
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 10,
                      right: 10,
                      top: 10,
                      bottom: -8,
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.cardAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border, width: 2.2),
                        ),
                      ),
                    ),
                    NotchedTicketCard(
                      doubleInnerLine: true,
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              StampBadge(
                                label: (prompt?.intensity ?? TableIntensity.normal)
                                    .label,
                                backgroundColor:
                                    prompt?.intensity == TableIntensity.spicy
                                        ? p.danger
                                        : p.primary,
                                textColor:
                                    prompt?.intensity == TableIntensity.spicy
                                        ? p.dangerInk
                                        : p.primaryInk,
                                fontSize: 11,
                              ),
                              Text(
                                '${_index + 1}/${_deck.length}',
                                style: PreviaTypography.mono(p.mutedText, size: 13),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 118),
                            child: Center(
                              child: Text(
                                prompt?.text ?? 'Cargando frases...',
                                textAlign: TextAlign.center,
                                style: PreviaTypography.display(
                                  p.cardText,
                                  size: 27,
                                  height: 1.12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Si lo hiciste, toca tu ficha y toma 1 trago',
                            textAlign: TextAlign.center,
                            style: PreviaTypography.body(p.mutedText, size: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                if (players.isNotEmpty)
                  TactileCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '¿QUIÉNES TOMARON? (+1 TRAGO)',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.display(p.cardText, size: 16),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: players.map((pl) {
                            final drank = _drankThisRound.contains(pl.id);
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
                                  boxShadow: drank
                                      ? [
                                          BoxShadow(
                                            color: p.shadow,
                                            offset: const Offset(2, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    AvatarCoaster(
                                      avatarId: pl.avatarId,
                                      size: 26,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      pl.nickname,
                                      style: PreviaTypography.body(
                                        drank ? p.primaryInk : p.cardText,
                                        size: 13.5,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    if (drank) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 16,
                                        color: p.primaryInk,
                                      ),
                                    ] else if (table?.trackDrinks == true) ...[
                                      const SizedBox(width: 5),
                                      Text(
                                        '(${pl.drinks})',
                                        style: PreviaTypography.mono(
                                          p.mutedText,
                                          size: 11.5,
                                        ),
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

                const SizedBox(height: 16),

                TactileButton(
                  label: 'SIGUIENTE FRASE',
                  variant: TactileVariant.primary,
                  height: 52,
                  fontSize: 20,
                  onPressed: _nextPrompt,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
