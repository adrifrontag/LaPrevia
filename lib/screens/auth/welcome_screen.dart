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
                  onTap: () => state.enterAsGuest(),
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
