import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/tactile_controls.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nicknameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  AvatarId _avatar = AvatarId.dice;
  bool _isOver18 = true;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _nicknameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    final err = await context.read<AppState>().registerAccount(
          nickname: _nicknameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          avatarId: _avatar,
          isOver18: _isOver18,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final p = PreviaThemeScope.of(context);

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
              const SizedBox(height: 8),
              TactileCard(
                padding: const EdgeInsets.all(18),
                borderRadius: 16,
                child: Column(
                  children: [
                    Text(
                      'CREAR CUENTA',
                      style: PreviaTypography.display(p.cardText, size: 28),
                    ),
                    const SizedBox(height: 10),
                    TactileSegmented<AuthView>(
                      options: const [
                        (value: AuthView.login, label: 'ENTRAR'),
                        (value: AuthView.register, label: 'REGISTRO'),
                      ],
                      selected: AuthView.register,
                      onSelected: (v) {
                        if (v == AuthView.login) {
                          state.setAuthView(AuthView.login);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TactileInput(
                      label: 'APODO EN LA MESA',
                      controller: _nicknameCtrl,
                      hintText: 'Ej. CachoMaster',
                    ),
                    const SizedBox(height: 10),
                    TactileInput(
                      label: 'CORREO ELECTRÓNICO',
                      controller: _emailCtrl,
                      hintText: 'ejemplo@correo.com',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 10),
                    TactileInput(
                      label: 'CONTRASEÑA',
                      controller: _passwordCtrl,
                      hintText: 'Mínimo 6 caracteres',
                      obscureText: true,
                    ),
                    const SizedBox(height: 14),
                    const StarTitle(text: 'ELIGE TU FICHA', fontSize: 17),
                    const SizedBox(height: 10),
                    AvatarCoasterPicker(
                      selected: _avatar,
                      onSelected: (a) => setState(() => _avatar = a),
                      coasterSize: 52,
                    ),
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () {
                        SoundService.instance.play(PreviaSfx.tap);
                        setState(() => _isOver18 = !_isOver18);
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: _isOver18 ? p.ink : p.inputBg,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(color: p.border, width: 2),
                            ),
                            child: _isOver18
                                ? Icon(
                                    Icons.check,
                                    size: 16,
                                    color: p.isDark ? p.background : p.card,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Soy mayor de 18 años (+18)',
                              style: PreviaTypography.body(
                                p.cardText,
                                size: 14,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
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
                    const SizedBox(height: 14),
                    TactileButton(
                      label: _busy ? 'CREANDO...' : 'CREAR CUENTA',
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
