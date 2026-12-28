import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/tactile_controls.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _showGuestEntryDialog(
    BuildContext context,
    AppState state,
  ) async {
    final result = await showDialog<({String name, AvatarId avatar})>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => _GuestEntryDialog(state: state),
    );
    if (result != null) {
      await state.enterAsGuest(result.name, result.avatar);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final pendingCode = state.pendingInviteCode;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CrestArchCard(
                  child: Column(
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        'LA',
                        style: PreviaTypography.display(
                          p.cardText,
                          size: 40,
                          weight: FontWeight.w800,
                          height: 0.88,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'PREVIA',
                          style: PreviaTypography.display(
                            p.cardText,
                            size: 62,
                            weight: FontWeight.w800,
                            letterSpacing: 1.4,
                            height: 0.90,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.isDark ? p.primary : p.ink,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: p.border, width: 1.8),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'JUEGOS DE MESA Y BARRA',
                            style: PreviaTypography.display(
                              p.isDark ? p.primaryInk : p.paperProp,
                              size: 14.5,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Inner framed showcase matching 01 BIENVENIDA mockup
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: p.border.withValues(alpha: 0.65),
                            width: 1.4,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                AvatarCoaster(
                                  avatarId: AvatarId.dice,
                                  size: 44,
                                ),
                                AvatarCoaster(
                                  avatarId: AvatarId.mug,
                                  size: 44,
                                ),
                                AvatarCoaster(
                                  avatarId: AvatarId.spade,
                                  size: 44,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'CACHO · TODDYS · CULTURA CHUPÍSTICA',
                                textAlign: TextAlign.center,
                                style: PreviaTypography.display(
                                  p.cardText,
                                  size: 12.5,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                TactileButton(
                  label: pendingCode != null
                      ? 'ENTRAR A MESA $pendingCode'
                      : 'ENTRAR',
                  variant: TactileVariant.primary,
                  height: 50,
                  fontSize: 20,
                  onPressed: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    state.setAuthView(AuthView.login);
                  },
                ),
                const SizedBox(height: 10),
                TactileButton(
                  label: 'REGISTRARSE',
                  variant: TactileVariant.secondary,
                  height: 50,
                  fontSize: 20,
                  onPressed: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    state.setAuthView(AuthView.register);
                  },
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    _showGuestEntryDialog(context, state);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.casino_outlined,
                            size: 18,
                            color: p.onBackground,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'ENTRAR COMO INVITADO',
                            style: PreviaTypography.display(
                              p.onBackground,
                              size: 14.5,
                              letterSpacing: 0.8,
                            ).copyWith(decoration: TextDecoration.underline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuestEntryDialog extends StatefulWidget {
  const _GuestEntryDialog({required this.state});

  final AppState state;

  @override
  State<_GuestEntryDialog> createState() => _GuestEntryDialogState();
}

class _GuestEntryDialogState extends State<_GuestEntryDialog> {
  final TextEditingController _ctrl = TextEditingController();
  late final String _suggested = widget.state.randomHumanNickname();
  AvatarId _selectedAvatar = AvatarId.values.first;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final entered = _ctrl.text.trim();
    Navigator.of(context).pop((
      name: entered.isNotEmpty ? entered : _suggested,
      avatar: _selectedAvatar,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: NotchedTicketCard(
          padding: const EdgeInsets.all(18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StarTitle(
                  text: 'ENTRAR COMO INVITADO',
                  fontSize: 20,
                ),
                const SizedBox(height: 6),
                Text(
                  'Pon tu apodo para que te reconozcan en la mesa.',
                  textAlign: TextAlign.center,
                  style: PreviaTypography.body(p.mutedText, size: 13),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TactileInput(
                        controller: _ctrl,
                        label: 'TU APODO',
                        hintText: 'Ej. $_suggested',
                        maxLength: 18,
                        textCapitalization: TextCapitalization.words,
                        onSubmitted: (_) => _submit(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TactileButton(
                      label: 'AZAR',
                      expand: false,
                      variant: TactileVariant.secondary,
                      height: 46,
                      fontSize: 14,
                      onPressed: () {
                        SoundService.instance.play(PreviaSfx.tap);
                        setState(() {
                          _ctrl.text = widget.state.randomHumanNickname();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'ELIGE TU FICHA',
                  textAlign: TextAlign.center,
                  style: PreviaTypography.display(p.cardText, size: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: AvatarId.values.map((id) {
                    return GestureDetector(
                      onTap: () {
                        SoundService.instance.play(PreviaSfx.tap);
                        setState(() => _selectedAvatar = id);
                      },
                      child: AvatarCoaster(
                        avatarId: id,
                        size: 42,
                        selected: _selectedAvatar == id,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TactileButton(
                        label: 'CANCELAR',
                        variant: TactileVariant.secondary,
                        height: 44,
                        fontSize: 15,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton(
                        label: 'ENTRAR',
                        variant: TactileVariant.primary,
                        height: 44,
                        fontSize: 16,
                        onPressed: _submit,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
