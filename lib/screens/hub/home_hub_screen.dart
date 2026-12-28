import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/tactile_controls.dart';

class HomeHubScreen extends StatelessWidget {
  const HomeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final user = state.currentUser;
    final table = state.activeTable;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // Top Hub Bar (matches Screen 04)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    SoundService.instance.play(PreviaSfx.tap);
                    state.setTab(AppTab.perfil);
                  },
                  child: AvatarCoaster(
                    avatarId: user?.avatarId ?? AvatarId.dice,
                    size: 40,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      SoundService.instance.play(PreviaSfx.tap);
                      state.setTab(AppTab.mesa);
                    },
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.border, width: 2.2),
                        boxShadow: [
                          BoxShadow(color: p.shadow, offset: const Offset(2, 2)),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        table != null ? 'MESA: ${table.code}' : 'SIN MESA · CREAR',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PreviaTypography.mono(
                          p.cardText,
                          size: 13.5,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: state.cycleTheme,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border, width: 2.2),
                      boxShadow: [
                        BoxShadow(color: p.shadow, offset: const Offset(2, 2)),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.background,
                            border: Border.all(color: p.border, width: 1.5),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          p.id.label,
                          style: PreviaTypography.display(p.cardText, size: 13.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              child: Column(
                children: [
                  StarTitle(
                    text: 'ELIGE EL JUEGO',
                    color: p.onBackground,
                    fontSize: 28,
                  ),
                  const SizedBox(height: 10),
                  // 2 clear play modes: Local (1 phone) vs Online + Camera (any country)
                  if (table == null || table.mode == TableMode.local || state.isActiveTableHost) ...[
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: TactileSegmented<TableMode>(
                        options: const [
                          (value: TableMode.local, label: 'LOCAL · 1 CELULAR'),
                          (value: TableMode.online, label: 'ONLINE + CÁMARA'),
                        ],
                        selected: table?.mode ?? TableMode.local,
                        activeColor: (table?.mode ?? TableMode.local) == TableMode.online
                            ? p.success
                            : p.primary,
                        activeTextColor: (table?.mode ?? TableMode.local) == TableMode.online
                            ? p.successInk
                            : p.primaryInk,
                        onSelected: (m) => state.setTableMode(m),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (table?.mode ?? TableMode.local) == TableMode.online
                          ? 'Juega desde cualquier país con sala de video privada.'
                          : 'Pasen un solo celular por turnos, 100% sin internet.',
                      textAlign: TextAlign.center,
                      style: PreviaTypography.body(
                        p.onBackground.withValues(alpha: 0.85),
                        size: 11.5,
                      ),
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border, width: 2),
                      ),
                      child: Text(
                        'ESPERANDO AL ANFITRIÓN · Solo el host puede elegir y empezar el juego.',
                        textAlign: TextAlign.center,
                        style: PreviaTypography.display(p.primaryInk, size: 13),
                      ),
                    ),
                  ],
                  if (table != null) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        SoundService.instance.play(PreviaSfx.tap);
                        state.setTab(AppTab.mesa);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.card.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border, width: 2),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${table.name} · ${table.players.length} ${table.players.length == 1 ? 'jugador' : 'jugadores'} · ${table.intensity.label}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PreviaTypography.body(
                                  p.cardText,
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StampBadge(
                              label: 'VER MESA',
                              backgroundColor: p.primary,
                              textColor: p.primaryInk,
                              fontSize: 10.5,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 8),
                    Text(
                      'Toca un juego para empezar rápido o crea una mesa para sumar amigos.',
                      textAlign: TextAlign.center,
                      style: PreviaTypography.body(
                        p.onBackground.withValues(alpha: 0.88),
                        size: 12.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  LayoutBuilder(
                    builder: (context, gridConstraints) {
                      final w = gridConstraints.maxWidth;
                      final cols = w >= 780 ? 4 : (w >= 520 ? 3 : 2);
                      final ratio = cols >= 4
                          ? 1.0
                          : (cols == 3 ? 0.96 : (w < 340 ? 0.80 : 0.88));
                      return GridView.count(
                        crossAxisCount: cols,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: ratio,
                        children: GameId.values.map((game) {
                      final isActive = table?.currentGame == game &&
                          table?.status == TableStatus.playing;
                      return TactileCard(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        borderRadius: 14,
                        onTap: () => state.launchGame(game),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isActive)
                              Align(
                                alignment: Alignment.topRight,
                                child: StampBadge(
                                  label: 'EN CURSO',
                                  fontSize: 9.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: 4),
                            Expanded(
                              child: Center(
                                child: GameInkEmblem(
                                  gameId: game,
                                  size: 58,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              game.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: PreviaTypography.display(
                                p.cardText,
                                size: 17,
                                height: 1.0,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _shortGameHint(game),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PreviaTypography.body(
                                p.mutedText,
                                size: 11,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _shortGameHint(GameId game) {
    switch (game) {
      case GameId.cacho:
        return '5 dados y libreta';
      case GameId.cultura:
        return 'Responde con reloj';
      case GameId.toddys:
        return '1 dado · 1–6';
      case GameId.chupiolimpiadas:
        return '2 dados · 2–12';
      case GameId.impostor:
        return 'Encuentra al espía';
      case GameId.miradas:
        return 'Si miran, toman';
      case GameId.yoNunca:
        return 'Confesiones';
      case GameId.quienSoy:
        return '1 min en la frente';
      case GameId.ruleta:
        return 'Gira y cumple';
    }
  }
}
