import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/tactile_controls.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  String? _error;
  bool _sent = false;
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    final err = await context.read<AppState>().sendPasswordReset(_emailCtrl.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
      _sent = err == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final p = PreviaThemeScope.of(context);

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    state.setAuthView(AuthView.login);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left_rounded, color: p.onBackground),
                      Text(
                        'VOLVER AL ACCESO',
                        style: PreviaTypography.display(p.onBackground, size: 16),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              NotchedTicketCard(
                padding: const EdgeInsets.all(20),
                child: _sent
                    ? Column(
                        children: [
                          const StarTitle(text: 'ENLACE ENVIADO', fontSize: 25),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.success.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: p.success, width: 2),
                            ),
                            child: Text(
                              'Revisa tu bandeja de entrada (${_emailCtrl.text.trim()}) para restablecer tu contraseña y volver a la mesa.',
                              textAlign: TextAlign.center,
                              style: PreviaTypography.body(p.cardText, size: 14),
                            ),
                          ),
                          const SizedBox(height: 18),
                          TactileButton(
                            label: 'VOLVER A ENTRAR',
                            variant: TactileVariant.primary,
                            onPressed: () => state.setAuthView(AuthView.login),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          const StarTitle(text: 'RECUPERAR CLAVE', fontSize: 25),
                          const SizedBox(height: 8),
                          Text(
                            'Escribe tu correo electrónico y te enviaremos un enlace de recuperación.',
                            textAlign: TextAlign.center,
                            style: PreviaTypography.body(p.mutedText, size: 13.5),
                          ),
                          const SizedBox(height: 16),
                          TactileInput(
                            label: 'CORREO ELECTRÓNICO',
                            controller: _emailCtrl,
                            hintText: 'ejemplo@correo.com',
                            keyboardType: TextInputType.emailAddress,
                            errorText: _error,
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 16),
                          TactileButton(
                            label: _busy ? 'ENVIANDO...' : 'ENVIAR ENLACE',
                            variant: TactileVariant.primary,
                            disabled: _busy,
                            onPressed: _submit,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
