import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    final err = await context.read<AppState>().loginAccount(
          identifier: _identifierCtrl.text,
          password: _passwordCtrl.text,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  Future<void> _handleOAuth(String provider) async {
    final nameCtrl = TextEditingController(
      text: provider == 'Google' ? 'Mateo' : 'Sofi',
    );
    final confirmed = await showPrintedSheetDialog<bool>(
      context,
      builder: (ctx) {
        final p = PreviaThemeScope.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StarTitle(text: 'ENTRAR CON $provider'.toUpperCase(), fontSize: 20),
            const SizedBox(height: 8),
            Text(
              'Confirma tu apodo para esta mesa:',
              style: PreviaTypography.body(p.mutedText, size: 13.5),
            ),
            const SizedBox(height: 12),
            TactileInput(
              label: 'APODO EN LA MESA',
              controller: nameCtrl,
              hintText: 'Ej. Mateo',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TactileButton(
                    label: 'CANCELAR',
                    variant: TactileVariant.secondary,
                    height: 44,
                    fontSize: 16,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TactileButton(
                    label: 'CONTINUAR',
                    variant: TactileVariant.primary,
                    height: 44,
                    fontSize: 16,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
    if (confirmed == true && mounted) {
      await context.read<AppState>().signInWithProvider(
            provider,
            customName: nameCtrl.text,
          );
    }
    nameCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final p = PreviaThemeScope.of(context);

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    state.setAuthView(AuthView.welcome);
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_left_rounded, color: p.onBackground),
                      Text(
                        'VOLVER',
                        style: PreviaTypography.display(p.onBackground, size: 16),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TactileCard(
                padding: const EdgeInsets.all(20),
                borderRadius: 16,
                child: Column(
                  children: [
                    const StarTitle(text: 'INICIAR SESIÓN', fontSize: 28),
                    const SizedBox(height: 14),
                    TactileSegmented<AuthView>(
                      options: const [
                        (value: AuthView.login, label: 'ENTRAR'),
                        (value: AuthView.register, label: 'REGISTRO'),
                      ],
                      selected: AuthView.login,
                      onSelected: (v) {
                        if (v == AuthView.register) {
                          state.setAuthView(AuthView.register);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TactileInput(
                      label: 'CORREO O APODO',
                      controller: _identifierCtrl,
                      hintText: 'tu_apodo_o_correo',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    TactileInput(
                      label: 'CONTRASEÑA',
                      controller: _passwordCtrl,
                      hintText: '••••••••',
                      obscureText: true,
                      onSubmitted: (_) => _submit(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.danger.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: p.danger, width: 1.8),
                        ),
                        child: Text(
                          _error!,
                          style: PreviaTypography.body(
                            p.danger,
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TactileButton(
                      label: _busy ? 'ENTRANDO...' : 'ENTRAR A LA MESA',
                      variant: TactileVariant.primary,
                      disabled: _busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1.5,
                            color: p.border.withValues(alpha: 0.25),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'O',
                            style: PreviaTypography.display(p.mutedText, size: 15),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1.5,
                            color: p.border.withValues(alpha: 0.25),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton(
                            label: 'GOOGLE',
                            variant: TactileVariant.secondary,
                            height: 44,
                            fontSize: 16,
                            leading: Text(
                              'G',
                              style: PreviaTypography.display(p.cardText, size: 18),
                            ),
                            onPressed: () => _handleOAuth('Google'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TactileButton(
                            label: 'APPLE',
                            variant: TactileVariant.secondary,
                            height: 44,
                            fontSize: 16,
                            leading: Icon(Icons.apple, size: 19, color: p.cardText),
                            onPressed: () => _handleOAuth('Apple'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () {
                        SoundService.instance.play(PreviaSfx.tap);
                        state.setAuthView(AuthView.forgot);
                      },
                      child: Text(
                        '¿Olvidaste tu contraseña?',
                        style: PreviaTypography.body(
                          p.cardText,
                          size: 13.5,
                          weight: FontWeight.w500,
                        ).copyWith(decoration: TextDecoration.underline),
                      ),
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
