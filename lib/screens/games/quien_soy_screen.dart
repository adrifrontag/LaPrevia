import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    _timer?.cancel();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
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
          trailing: StampBadge(
            label: 'TURNO: $playerName',
            backgroundColor: p.primary,
            textColor: p.primaryInk,
            fontSize: 11.5,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    NotchedTicketCard(
                      doubleInnerLine: true,
                      padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!_running && !_roundEnded) ...[
                            StampBadge(
                              label: 'MODO HORIZONTAL · FRENTE',
                              backgroundColor: p.primary,
                              textColor: p.primaryInk,
                              fontSize: 12,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'PONTE EL CELULAR EN LA FRENTE SIN MIRAR',
                              textAlign: TextAlign.center,
                              style: PreviaTypography.display(
                                p.cardText,
                                size: 26,
                                height: 1.05,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 6,
                              children: const [
                                _MiniHintPill(step: '1', text: 'Pulsa Empezar'),
                                _MiniHintPill(step: '2', text: 'Haz preguntas SÍ / NO'),
                                _MiniHintPill(step: '3', text: '60s o tomas 2 tragos'),
                              ],
                            ),
                          ] else if (_running) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                StampBadge(
                                  label: _currentCard.category.toUpperCase(),
                                  backgroundColor: p.primary,
                                  textColor: p.primaryInk,
                                  fontSize: 12,
                                ),
                                Text(
                                  '$mm:$ss',
                                  style: PreviaTypography.mono(
                                    _secondsLeft <= 10 ? p.danger : p.cardText,
                                    size: 28,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 74),
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _currentCard.word.toUpperCase(),
                                    textAlign: TextAlign.center,
                                    style: PreviaTypography.display(
                                      p.cardText,
                                      size: 46,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              height: 10,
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
                              fontSize: 13,
                            ),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'ERAS: ${_currentCard.word.toUpperCase()}',
                                textAlign: TextAlign.center,
                                style: PreviaTypography.display(
                                  p.cardText,
                                  size: 32,
                                  height: 1.04,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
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
                    const SizedBox(height: 12),
                    if (!_running && !_roundEnded)
                      TactileButton(
                        label: 'EMPEZAR (01:00)',
                        variant: TactileVariant.primary,
                        height: 50,
                        fontSize: 20,
                        onPressed: _startRound,
                      )
                    else if (_running)
                      Row(
                        children: [
                          Expanded(
                            child: TactileButton(
                              label: 'NO ADIVINÓ · +2',
                              variant: TactileVariant.danger,
                              height: 48,
                              fontSize: 16.5,
                              onPressed: () => _finishRound(guessed: false),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TactileButton(
                              label: 'ADIVINÓ ✓',
                              variant: TactileVariant.success,
                              height: 48,
                              fontSize: 18,
                              onPressed: () => _finishRound(guessed: true),
                            ),
                          ),
                        ],
                      )
                    else
                      TactileButton(
                        label: 'SIGUIENTE JUGADOR',
                        variant: TactileVariant.primary,
                        height: 48,
                        fontSize: 19,
                        onPressed: _nextPlayer,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniHintPill extends StatelessWidget {
  const _MiniHintPill({required this.step, required this.text});

  final String step;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.cardAlt,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              step,
              style: PreviaTypography.display(p.primaryInk, size: 11),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: PreviaTypography.body(p.cardText, size: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}
