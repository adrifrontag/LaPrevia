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
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

enum _ImpostorPhase { setup, reveal, playing, ended }

class ImpostorScreen extends StatefulWidget {
  const ImpostorScreen({super.key});

  @override
  State<ImpostorScreen> createState() => _ImpostorScreenState();
}

class _ImpostorScreenState extends State<ImpostorScreen> {
  final math.Random _rand = math.Random();
  final _nameCtrl = TextEditingController();

  _ImpostorPhase _phase = _ImpostorPhase.setup;
  int _impostorCount = 1;
  bool _giveCategoryHint = true;
  int _round = 1;

  List<Player> _matchPlayers = [];
  Set<String> _impostorIds = {};
  Set<String> _eliminatedIds = {};
  ImpostorWord? _secretWord;
  int _revealIdx = 0;
  bool _showingSecret = false;
  int _starterIdx = 0;
  String? _winnerBanner;

  @override
  void dispose() {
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

  void _startMatch() {
    final state = context.read<AppState>();
    final players = state.activeTable?.players ?? [];
    if (players.length < 3) {
      state.showToast('Necesitas al menos 3 jugadores para jugar Impostor.', isError: true);
      return;
    }

    final maxImpostors = math.min(3, math.max(1, (players.length - 1) ~/ 2));
    final actualCount = _impostorCount.clamp(1, maxImpostors);

    final indices = List<int>.generate(players.length, (i) => i)..shuffle(_rand);
    final chosenImpostors = indices.take(actualCount).map((i) => players[i].id).toSet();
    final word = DefaultDecksData.impostorWords[
      _rand.nextInt(DefaultDecksData.impostorWords.length)
    ];

    setState(() {
      _matchPlayers = List<Player>.from(players);
      _impostorCount = actualCount;
      _impostorIds = chosenImpostors;
      _eliminatedIds = {};
      _secretWord = word;
      _revealIdx = 0;
      _showingSecret = false;
      _starterIdx = _rand.nextInt(players.length);
      _round = 1;
      _winnerBanner = null;
      _phase = _ImpostorPhase.reveal;
    });
    SoundService.instance.play(PreviaSfx.cardSlide);
  }

  void _advanceReveal() {
    SoundService.instance.play(PreviaSfx.tap);
    if (_revealIdx + 1 >= _matchPlayers.length) {
      setState(() {
        _showingSecret = false;
        _phase = _ImpostorPhase.playing;
      });
      SoundService.instance.play(PreviaSfx.turnBell);
    } else {
      setState(() {
        _revealIdx++;
        _showingSecret = false;
      });
    }
  }

  Future<void> _voteOut(Player suspect) async {
    if (_eliminatedIds.contains(suspect.id)) return;
    final ok = await showPrintedConfirm(
      context,
      title: '¿EXPULSAR A ${suspect.nickname.toUpperCase()}?',
      message: 'La mesa vota por eliminar a ${suspect.nickname}. Se revelará si era Impostor.',
      confirmLabel: 'EXPULSAR',
      confirmVariant: TactileVariant.danger,
    );
    if (!ok || !mounted) return;

    final wasImpostor = _impostorIds.contains(suspect.id);
    setState(() {
      _eliminatedIds.add(suspect.id);
    });

    final state = context.read<AppState>();
    if (wasImpostor) {
      SoundService.instance.play(PreviaSfx.wheelWin);
      state.showToast('¡${suspect.nickname} ERA IMPOSTOR!');
    } else {
      SoundService.instance.play(PreviaSfx.buzzer);
      state.showToast('${suspect.nickname} era inocente · ¡+1 trago!', isError: true);
      if (state.activeTable?.trackDrinks == true) {
        await state.addPlayerDrink(suspect.id, 1);
      }
    }

    final remainingImpostors =
        _impostorIds.where((id) => !_eliminatedIds.contains(id)).length;
    final remainingInnocents = _matchPlayers
        .where((pl) => !_impostorIds.contains(pl.id) && !_eliminatedIds.contains(pl.id))
        .length;

    if (remainingImpostors == 0) {
      setState(() {
        _winnerBanner = '¡GANARON LOS INOCENTES! Atraparon al impostor.';
        _phase = _ImpostorPhase.ended;
      });
    } else if (remainingInnocents <= remainingImpostors) {
      setState(() {
        _winnerBanner = '¡GANÓ EL IMPOSTOR! Engañó a la mesa.';
        _phase = _ImpostorPhase.ended;
      });
    } else {
      setState(() => _round++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final players = state.activeTable?.players ?? [];

    return Column(
      children: [
        PreviaTopBar(
          title: 'IMPOSTOR',
          onBack: state.exitActiveGame,
          trailing: _phase == _ImpostorPhase.playing
              ? StampBadge(
                  label: 'RONDA $_round',
                  fontSize: 12.5,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                )
              : null,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: switch (_phase) {
              _ImpostorPhase.setup => _buildSetup(p, players),
              _ImpostorPhase.reveal => _buildReveal(p),
              _ImpostorPhase.playing => _buildPlaying(p),
              _ImpostorPhase.ended => _buildEnded(p),
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSetup(PreviaPalette p, List<Player> players) {
    final maxImpostors = math.min(3, math.max(1, (players.length - 1) ~/ 2));
    return Column(
      children: [
        NotchedTicketCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: StarTitle(text: 'CONFIGURAR RONDA', fontSize: 23)),
              const SizedBox(height: 6),
              Text(
                'Todos reciben una palabra secreta menos el Impostor. Agréguense abajo para pasar el celular.',
                textAlign: TextAlign.center,
                style: PreviaTypography.body(p.mutedText, size: 12.5),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TactileInput(
                      label: 'AGREGAR JUGADOR',
                      controller: _nameCtrl,
                      hintText: 'Ej. Diego',
                      maxLength: 18,
                      textCapitalization: TextCapitalization.words,
                      onSubmitted: (_) => _addQuickPlayer(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: TactileButton(
                      label: 'SUMAR',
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
              Text(
                'JUGADORES (${players.length})',
                style: PreviaTypography.display(p.cardText, size: 14),
              ),
              const SizedBox(height: 6),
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
              const SizedBox(height: 14),
              Text(
                'CANTIDAD DE IMPOSTORES',
                style: PreviaTypography.display(p.cardText, size: 14),
              ),
              const SizedBox(height: 6),
              TactileSegmented<int>(
                options: [
                  const (value: 1, label: '1 IMPOSTOR'),
                  if (maxImpostors >= 2) const (value: 2, label: '2 IMPOSTORES'),
                  if (maxImpostors >= 3) const (value: 3, label: '3'),
                ],
                selected: _impostorCount.clamp(1, maxImpostors),
                onSelected: (v) => setState(() => _impostorCount = v),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Dar pista de categoría al impostor',
                      style: PreviaTypography.body(p.cardText, size: 13.5, weight: FontWeight.w500),
                    ),
                  ),
                  TactileSwitch(
                    value: _giveCategoryHint,
                    onChanged: (v) => setState(() => _giveCategoryHint = v),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TactileButton(
          label: players.length < 3
              ? 'AGREGA AL MENOS ${3 - players.length} MÁS'
              : 'REPARTIR ROLES',
          variant: TactileVariant.primary,
          height: 52,
          fontSize: 20,
          disabled: players.length < 3,
          onPressed: _startMatch,
        ),
      ],
    );
  }

  Widget _buildReveal(PreviaPalette p) {
    final current = _matchPlayers[_revealIdx];
    final isImpostor = _impostorIds.contains(current.id);

    return Column(
      children: [
        StampBadge(
          label: 'JUGADOR ${_revealIdx + 1} DE ${_matchPlayers.length}',
          backgroundColor: p.card,
          textColor: p.cardText,
          fontSize: 13,
        ),
        const SizedBox(height: 12),
        NotchedTicketCard(
          doubleInnerLine: true,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            children: [
              AvatarCoaster(avatarId: current.avatarId, size: 64),
              const SizedBox(height: 10),
              Text(
                'PÁSALE EL CELULAR A',
                style: PreviaTypography.display(p.mutedText, size: 15),
              ),
              Text(
                current.nickname.toUpperCase(),
                style: PreviaTypography.display(p.cardText, size: 32),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTapDown: (_) {
                  SoundService.instance.play(PreviaSfx.cardSlide);
                  setState(() => _showingSecret = true);
                },
                onTapUp: (_) => setState(() => _showingSecret = false),
                onTapCancel: () => setState(() => _showingSecret = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 110),
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 128),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _showingSecret
                        ? (isImpostor ? p.danger : p.success)
                        : p.cardAlt,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border, width: 2.5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: _showingSecret
                        ? [
                            Text(
                              isImpostor
                                  ? '¡ERES IMPOSTOR!'
                                  : (_secretWord?.word.toUpperCase() ?? ''),
                              textAlign: TextAlign.center,
                              style: PreviaTypography.display(
                                isImpostor ? p.dangerInk : p.successInk,
                                size: 32,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isImpostor
                                  ? (_giveCategoryHint
                                      ? 'Pista de categoría: ${_secretWord?.category}'
                                      : 'Finge saber la palabra sin delatarte')
                                  : 'Categoría: ${_secretWord?.category}',
                              textAlign: TextAlign.center,
                              style: PreviaTypography.body(
                                isImpostor ? p.dangerInk : p.successInk,
                                size: 13.5,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ]
                        : [
                            Icon(Icons.visibility_off_rounded, size: 34, color: p.cardText),
                            const SizedBox(height: 8),
                            Text(
                              'MANTÉN PULSADO\nPARA VER TU ROL',
                              textAlign: TextAlign.center,
                              style: PreviaTypography.display(p.cardText, size: 19),
                            ),
                          ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TactileButton(
          label: _revealIdx + 1 >= _matchPlayers.length
              ? 'EMPEZAR DISCUSIÓN'
              : 'LISTO · SIGUIENTE JUGADOR',
          variant: TactileVariant.primary,
          height: 52,
          fontSize: 19,
          onPressed: _advanceReveal,
        ),
      ],
    );
  }

  Widget _buildPlaying(PreviaPalette p) {
    final starter = _matchPlayers[_starterIdx % _matchPlayers.length];
    final remainingImpostors =
        _impostorIds.where((id) => !_eliminatedIds.contains(id)).length;

    return Column(
      children: [
        NotchedTicketCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              StarTitle(text: 'RONDA $_round DE PISTAS', fontSize: 22),
              const SizedBox(height: 6),
              Text(
                'Empieza hablando: ${starter.nickname.toUpperCase()}',
                style: PreviaTypography.display(p.primary, size: 19),
              ),
              const SizedBox(height: 6),
              Text(
                'Cada uno dice UNA palabra o pista corta. Cuando estén listos, toquen al sospechoso para expulsarlo.',
                textAlign: TextAlign.center,
                style: PreviaTypography.body(p.mutedText, size: 12.5),
              ),
              const SizedBox(height: 10),
              StampBadge(
                label: 'IMPOSTORES ACTIVOS: $remainingImpostors',
                backgroundColor: p.danger,
                textColor: p.dangerInk,
                fontSize: 12,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TactileCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'VOTACIÓN DE LA MESA',
                style: PreviaTypography.display(p.cardText, size: 18),
              ),
              const SizedBox(height: 8),
              ..._matchPlayers.map((pl) {
                final eliminated = _eliminatedIds.contains(pl.id);
                final wasImp = _impostorIds.contains(pl.id);
                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: p.border.withValues(alpha: 0.16),
                        width: 1.2,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      AvatarCoaster(avatarId: pl.avatarId, size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          pl.nickname,
                          style: PreviaTypography.body(
                            eliminated ? p.mutedText : p.cardText,
                            size: 15,
                            weight: FontWeight.w600,
                          ).copyWith(
                            decoration: eliminated ? TextDecoration.lineThrough : null,
                          ),
                        ),
                      ),
                      if (eliminated)
                        StampBadge(
                          label: wasImp ? 'IMPOSTOR' : 'INOCENTE',
                          backgroundColor: wasImp ? p.danger : p.cardAlt,
                          textColor: wasImp ? p.dangerInk : p.mutedText,
                          fontSize: 11,
                        )
                      else
                        TactileButton(
                          label: 'EXPULSAR',
                          variant: TactileVariant.secondary,
                          expand: false,
                          height: 34,
                          fontSize: 13.5,
                          onPressed: () => _voteOut(pl),
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TactileButton(
          label: 'REVELAR PALABRA Y TERMINAR',
          variant: TactileVariant.secondary,
          height: 44,
          fontSize: 15,
          onPressed: () => setState(() {
            _winnerBanner = 'PARTIDA TERMINADA';
            _phase = _ImpostorPhase.ended;
          }),
        ),
      ],
    );
  }

  Widget _buildEnded(PreviaPalette p) {
    final impostorNames = _matchPlayers
        .where((pl) => _impostorIds.contains(pl.id))
        .map((pl) => pl.nickname)
        .join(', ');

    return Column(
      children: [
        NotchedTicketCard(
          doubleInnerLine: true,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const InkCrownBadge(size: 38),
              const SizedBox(height: 8),
              StarTitle(text: _winnerBanner ?? 'FIN DE RONDA', fontSize: 22),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.cardAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border, width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                      'LA PALABRA SECRETA ERA',
                      style: PreviaTypography.display(p.mutedText, size: 13),
                    ),
                    Text(
                      (_secretWord?.word ?? '').toUpperCase(),
                      style: PreviaTypography.display(p.cardText, size: 30),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'IMPOSTOR(ES): ${impostorNames.toUpperCase()}',
                      textAlign: TextAlign.center,
                      style: PreviaTypography.display(p.danger, size: 16),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TactileButton(
          label: 'SIGUIENTE RONDA',
          variant: TactileVariant.primary,
          height: 52,
          fontSize: 20,
          onPressed: _startMatch,
        ),
        const SizedBox(height: 10),
        TactileButton(
          label: 'CONFIGURAR JUGADORES',
          variant: TactileVariant.secondary,
          height: 44,
          fontSize: 16,
          onPressed: () => setState(() => _phase = _ImpostorPhase.setup),
        ),
      ],
    );
  }
}
