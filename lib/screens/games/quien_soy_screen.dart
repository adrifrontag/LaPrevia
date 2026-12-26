import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/default_decks.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/tactile_controls.dart';

class QuienSoyScreen extends StatefulWidget {
  const QuienSoyScreen({super.key});

  @override
  State<QuienSoyScreen> createState() => _QuienSoyScreenState();
}

class _QuienSoyScreenState extends State<QuienSoyScreen> {
  static const int _roundSeconds = 60;
  final math.Random _rand = math.Random();

  late List<({String word, String category})> _deck;
  int _index = 0;
  int _secondsLeft = _roundSeconds;
  bool _running = false;
  bool _roundEnded = false;
  bool _guessed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _deck = [...DefaultDecksData.quienSoyCards]..shuffle(_rand);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  ({String word, String category}) get _currentCard => _deck[_index];

  void _startRound() {
    _timer?.cancel();
    setState(() {
      _running = true;
      _roundEnded = false;
      _guessed = false;
      _secondsLeft = _roundSeconds;
    });
    SoundService.instance.play(PreviaSfx.turnBell);

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_running) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
        if (_secondsLeft <= 5) {
          SoundService.instance.play(PreviaSfx.clockTick);
        }
      } else {
        _finishRound(guessed: false);
      }
    });
  }

  Future<void> _finishRound({required bool guessed}) async {
    _timer?.cancel();
    final state = context.read<AppState>();
    final table = state.activeTable;
    final player = table?.activePlayer;

    setState(() {
      _running = false;
      _roundEnded = true;
      _guessed = guessed;
      if (!guessed) _secondsLeft = 0;
    });

    if (player != null) {
      if (guessed) {
        await state.addPlayerScore(player.id, 1);
        SoundService.instance.play(PreviaSfx.wheelWin);
        state.showToast('¡${player.nickname} adivinó!');
      } else {
        await state.addPlayerDrink(player.id, 2);
        SoundService.instance.play(PreviaSfx.buzzer);
        state.showToast('${player.nickname} no adivinó · +2 tragos', isError: true);
      }
    }
  }

  Future<void> _nextPlayer() async {
    final state = context.read<AppState>();
    await state.advanceTurn();
    SoundService.instance.play(PreviaSfx.tap);
    setState(() {
      if (_index + 1 >= _deck.length) {
        _deck.shuffle(_rand);
        _index = 0;
      } else {
        _index++;
      }
      _running = false;
      _roundEnded = false;
      _guessed = false;
      _secondsLeft = _roundSeconds;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final playerName = state.activeTable?.activePlayer.nickname.toUpperCase() ?? 'MESA';
    final mm = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secondsLeft % 60).toString().padLeft(2, '0');
    final progress = _secondsLeft / _roundSeconds;

    return Column(
      children: [
        PreviaTopBar(
          title: '¿QUIÉN SOY?',
          onBack: state.exitActiveGame,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            child: Column(
              children: [
                StampBadge(
                  label: 'TURNO: $playerName',
                  backgroundColor: p.card,
                  textColor: p.cardText,
                  fontSize: 13.5,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                ),
                const SizedBox(height: 14),

                NotchedTicketCard(
                  doubleInnerLine: true,
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                  child: Column(
                    children: [
                      if (!_running && !_roundEnded) ...[
                        StampBadge(
                          label: 'CELULAR EN LA FRENTE',
                          backgroundColor: p.primary,
                          textColor: p.primaryInk,
                          fontSize: 12,
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'PONTE EL CELULAR EN LA FRENTE SIN MIRAR',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.display(
                            p.cardText,
                            size: 27,
                            height: 1.08,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Cuando estés listo, pulsa EMPEZAR. Tienes 1 minuto para hacer preguntas de SÍ o NO a tus amigos.',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.body(p.mutedText, size: 13.5),
                        ),
                      ] else if (_running) ...[
                        StampBadge(
                          label: _currentCard.category.toUpperCase(),
                          backgroundColor: p.primary,
                          textColor: p.primaryInk,
                          fontSize: 12.5,
                        ),
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 96),
                          child: Center(
                            child: Text(
                              _currentCard.word.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: PreviaTypography.display(
                                p.cardText,
                                size: 38,
                                height: 1.02,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          height: 1.5,
                          color: p.border.withValues(alpha: 0.25),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '$mm:$ss',
                          style: PreviaTypography.mono(
                            _secondsLeft <= 10 ? p.danger : p.cardText,
                            size: 38,
                            letterSpacing: 2.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 12,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: p.cardAlt,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: p.border, width: 2),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress.clamp(0.0, 1.0),
                            child: Container(
                              color: _secondsLeft <= 10 ? p.danger : p.primary,
                            ),
                          ),
                        ),
                      ] else ...[
                        StampBadge(
                          label: _guessed ? '¡ADIVINASTE!' : '¡SE ACABÓ EL MINUTO!',
                          backgroundColor: _guessed ? p.success : p.danger,
                          textColor: _guessed ? p.successInk : p.dangerInk,
                          fontSize: 13.5,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'ERAS: ${_currentCard.word.toUpperCase()}',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.display(
                            p.cardText,
                            size: 30,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _guessed
                              ? '¡Excelente! +1 punto para $playerName.'
                              : 'No lograste adivinar a tiempo. Te toca tomar +2 tragos.',
                          textAlign: TextAlign.center,
                          style: PreviaTypography.body(p.mutedText, size: 13.5),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                if (!_running && !_roundEnded)
                  TactileButton(
                    label: 'EMPEZAR (01:00)',
                    variant: TactileVariant.primary,
                    height: 54,
                    fontSize: 21,
                    onPressed: _startRound,
                  )
                else if (_running) ...[
                  TactileButton(
                    label: 'ADIVINÓ ✓',
                    variant: TactileVariant.success,
                    height: 52,
                    fontSize: 20,
                    onPressed: () => _finishRound(guessed: true),
                  ),
                  const SizedBox(height: 10),
                  TactileButton(
                    label: 'NO ADIVINÓ · +2 TRAGOS',
                    variant: TactileVariant.danger,
                    height: 50,
                    fontSize: 18,
                    onPressed: () => _finishRound(guessed: false),
                  ),
                ] else
                  TactileButton(
                    label: 'SIGUIENTE JUGADOR',
                    variant: TactileVariant.primary,
                    height: 52,
                    fontSize: 20,
                    onPressed: _nextPlayer,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
