import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class TableSummaryScreen extends StatelessWidget {
  const TableSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;

    if (table == null) return const SizedBox.shrink();

    final sorted = [...table.players]..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        if (byScore != 0) return byScore;
        return a.drinks.compareTo(b.drinks);
      });

    final first = sorted.isNotEmpty ? sorted[0] : null;
    final second = sorted.length > 1 ? sorted[1] : null;
    final third = sorted.length > 2 ? sorted[2] : null;

    return Column(
      children: [
        PreviaTopBar(
          title: 'RESUMEN DE MESA',
          onBack: state.closeSummaryToLobby,
          trailing: StampBadge(
            label: table.code,
            backgroundColor: p.cardAlt,
            textColor: p.cardText,
            mono: true,
            fontSize: 13,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              children: [
                NotchedTicketCard(
                  scallopSides: true,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    children: [
                      Text(
                        'TABLA DE LA NOCHE',
                        style: PreviaTypography.display(p.cardText, size: 25),
                      ),
                      const SizedBox(height: 6),
                      const InkCrownBadge(size: 32),
                      const SizedBox(height: 4),
                      if (first != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              flex: 10,
                              child: second != null
                                  ? _PodiumTile(
                                      place: '2º',
                                      player: second,
                                      height: 70,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 12,
                              child: _PodiumTile(
                                place: '1º',
                                player: first,
                                height: 88,
                                isFirst: true,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 10,
                              child: third != null
                                  ? _PodiumTile(
                                      place: '3º',
                                      player: third,
                                      height: 62,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                TactileCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'JUGADORES (${sorted.length})',
                        style: PreviaTypography.display(p.cardText, size: 21),
                      ),
                      const SizedBox(height: 8),
                      ...sorted.map(
                        (player) => Container(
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
                              AvatarCoaster(avatarId: player.avatarId, size: 36),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  player.nickname,
                                  style: PreviaTypography.body(
                                    p.cardText,
                                    size: 15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (player.score > 0) ...[
                                StampBadge(
                                  label: '${player.score} pts',
                                  backgroundColor: p.primary,
                                  textColor: p.primaryInk,
                                  mono: true,
                                  fontSize: 11.5,
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (table.trackDrinks)
                                Text(
                                  '${player.drinks} ${player.drinks == 1 ? 'trago' : 'tragos'}',
                                  style: PreviaTypography.body(
                                    p.cardText,
                                    size: 13.5,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                TactileButton(
                  label: 'CAMBIAR JUEGO',
                  variant: TactileVariant.primary,
                  onPressed: () => state.setTab(AppTab.juegos),
                ),
                const SizedBox(height: 10),
                TactileButton(
                  label: 'REVANCHA',
                  variant: TactileVariant.secondary,
                  onPressed: () async {
                    final ok = await showPrintedConfirm(
                      context,
                      title: '¿REVANCHA?',
                      message: 'Se reiniciarán puntos y tragos a cero manteniendo la misma mesa y jugadores.',
                      confirmLabel: 'REINICIAR',
                      confirmVariant: TactileVariant.primary,
                    );
                    if (ok && context.mounted) {
                      await state.rematchTable();
                    }
                  },
                ),
                const SizedBox(height: 10),
                TactileButton(
                  label: 'CERRAR MESA',
                  variant: TactileVariant.danger,
                  onPressed: () async {
                    final ok = await showPrintedConfirm(
                      context,
                      title: 'CERRAR MESA',
                      message: 'Se guardará el resumen de "${table.name}" en tu historial de mesas.',
                      confirmLabel: 'CERRAR Y GUARDAR',
                      confirmVariant: TactileVariant.danger,
                    );
                    if (ok && context.mounted) {
                      await state.closeTable();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PodiumTile extends StatelessWidget {
  const _PodiumTile({
    required this.place,
    required this.player,
    required this.height,
    this.isFirst = false,
  });

  final String place;
  final Player player;
  final double height;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: isFirst ? p.primary.withValues(alpha: 0.25) : p.cardAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: p.border, width: 2.0),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            place,
            style: PreviaTypography.display(
              p.cardText,
              size: isFirst ? 26 : 20,
              height: 0.95,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${player.nickname.toUpperCase()} · ${player.score} pts',
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: PreviaTypography.display(
              p.cardText,
              size: isFirst ? 12.5 : 11,
              height: 1.05,
            ),
          ),
        ],
      ),
    );
  }
}
