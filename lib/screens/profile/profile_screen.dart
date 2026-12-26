import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _openEditProfileModal(BuildContext context, UserProfile user) async {
    final nameCtrl = TextEditingController(text: user.nickname);
    AvatarId avatar = user.avatarId;

    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StarTitle(text: 'EDITAR FICHA', fontSize: 22),
            const SizedBox(height: 12),
            TactileInput(
              label: 'APODO EN LA MESA',
              controller: nameCtrl,
              maxLength: 20,
            ),
            const SizedBox(height: 12),
            AvatarCoasterPicker(
              selected: avatar,
              onSelected: (a) => setModalState(() => avatar = a),
              coasterSize: 46,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TactileButton(
                    label: 'CANCELAR',
                    variant: TactileVariant.secondary,
                    height: 42,
                    fontSize: 15,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TactileButton(
                    label: 'GUARDAR',
                    variant: TactileVariant.primary,
                    height: 42,
                    fontSize: 15,
                    onPressed: () async {
                      await context.read<AppState>().updateProfile(
                            nickname: nameCtrl.text,
                            avatarId: avatar,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
  }

  Future<void> _openHistoryModal(BuildContext context) async {
    final history = context.read<AppState>().history;
    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) {
        final p = PreviaThemeScope.of(ctx);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const StarTitle(text: 'HISTORIAL DE MESAS', fontSize: 22),
            const SizedBox(height: 10),
            if (history.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Todavía no cerraste ninguna mesa.\nCuando cierres una mesa desde Resumen, aparecerá aquí.',
                  textAlign: TextAlign.center,
                  style: PreviaTypography.body(p.mutedText, size: 13.5),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: history.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final item = history[idx];
                    final winner = item.scoreboard.isNotEmpty
                        ? item.scoreboard.first
                        : null;
                    final d = item.date;
                    final dateStr =
                        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: p.cardAlt,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border, width: 1.8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.name.toUpperCase(),
                                  style: PreviaTypography.display(p.cardText, size: 16),
                                ),
                              ),
                              Text(
                                dateStr,
                                style: PreviaTypography.mono(p.mutedText, size: 12),
                              ),
                            ],
                          ),
                          if (winner != null)
                            Text(
                              'Ganador: ${winner.nickname} (${winner.score} pts)',
                              style: PreviaTypography.body(
                                p.cardText,
                                size: 13,
                                weight: FontWeight.w600,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: item.scoreboard.map((pl) {
                              return Text(
                                '${pl.nickname}: ${pl.score}pts / ${pl.drinks}t',
                                style: PreviaTypography.body(p.mutedText, size: 11.5),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 14),
            TactileButton(
              label: 'CERRAR',
              variant: TactileVariant.primary,
              height: 42,
              fontSize: 16,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    final table = state.activeTable;
    final roleLabel = user.isGuest
        ? 'INVITADO'
        : (table != null && table.hostId == user.id ? 'ANFITRIÓN' : 'JUGADOR');

    return Column(
      children: [
        const PreviaTopBar(title: 'PERFIL Y AJUSTES'),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              children: [
                // User Ticket Card
                NotchedTicketCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => _openEditProfileModal(context, user),
                        child: Row(
                          children: [
                            AvatarCoaster(avatarId: user.avatarId, size: 58),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.nickname.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PreviaTypography.display(p.cardText, size: 28),
                                  ),
                                  const SizedBox(height: 2),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      StampBadge(label: roleLabel, fontSize: 10.5),
                                      Text(
                                        'Toca para editar',
                                        style: PreviaTypography.body(p.mutedText, size: 11.5),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.edit_outlined, size: 20, color: p.mutedText),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _StatBox(
                            value: '${user.stats.games}',
                            label: 'PARTIDAS',
                          ),
                          const SizedBox(width: 8),
                          _StatBox(
                            value: '${user.stats.tables}',
                            label: 'MESAS',
                          ),
                          const SizedBox(width: 8),
                          _StatBox(
                            value: '${user.stats.bestScore}',
                            label: 'RÉCORD',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Appearance + Settings Card
                TactileCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'APARIENCIA',
                        style: PreviaTypography.display(p.cardText, size: 18),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _ThemeSwatchTile(
                            themeId: PreviaThemeId.pano,
                            swatchColor: const Color(0xFF1E4D3B),
                            selected: state.themeId == PreviaThemeId.pano,
                            onTap: () => state.setTheme(PreviaThemeId.pano),
                          ),
                          const SizedBox(width: 8),
                          _ThemeSwatchTile(
                            themeId: PreviaThemeId.papel,
                            swatchColor: const Color(0xFFE8DEC5),
                            selected: state.themeId == PreviaThemeId.papel,
                            onTap: () => state.setTheme(PreviaThemeId.papel),
                          ),
                          const SizedBox(width: 8),
                          _ThemeSwatchTile(
                            themeId: PreviaThemeId.pizarra,
                            swatchColor: const Color(0xFF1D2120),
                            selected: state.themeId == PreviaThemeId.pizarra,
                            onTap: () => state.setTheme(PreviaThemeId.pizarra),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(height: 1.5, color: p.border.withValues(alpha: 0.16)),
                      const SizedBox(height: 10),
                      Text(
                        'AJUSTES',
                        style: PreviaTypography.display(p.cardText, size: 18),
                      ),
                      const SizedBox(height: 8),
                      _SwitchRow(
                        label: 'Efectos de sonido',
                        value: state.settings.soundEnabled,
                        onChanged: (v) => state.updateSettings(
                          state.settings.copyWith(soundEnabled: v),
                        ),
                      ),
                      _SwitchRow(
                        label: 'Vibración',
                        value: state.settings.vibrationEnabled,
                        onChanged: (v) => state.updateSettings(
                          state.settings.copyWith(vibrationEnabled: v),
                        ),
                      ),
                      _SwitchRow(
                        label: 'Tapado por defecto',
                        value: state.settings.cachoTapadoDefault,
                        onChanged: (v) => state.updateSettings(
                          state.settings.copyWith(cachoTapadoDefault: v),
                        ),
                      ),
                      _SwitchRow(
                        label: 'Recordatorio de agua (30 min)',
                        value: state.settings.waterReminderEnabled,
                        onChanged: (v) => state.updateSettings(
                          state.settings.copyWith(waterReminderEnabled: v),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(height: 1.5, color: p.border.withValues(alpha: 0.16)),
                      _NavRow(
                        label: 'HISTORIAL DE MESAS (${state.history.length})',
                        onTap: () {
                          SoundService.instance.play(PreviaSfx.tap);
                          _openHistoryModal(context);
                        },
                      ),
                      _NavRow(
                        label: 'REGLAS Y MAZOS',
                        onTap: () {
                          SoundService.instance.play(PreviaSfx.tap);
                          state.setTab(AppTab.reglas);
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                TactileButton(
                  label: 'CERRAR SESIÓN',
                  variant: TactileVariant.danger,
                  onPressed: () async {
                    final ok = await showPrintedConfirm(
                      context,
                      title: 'CERRAR SESIÓN',
                      message: user.isGuest
                          ? '¿Salir de tu sesión de invitado actual?'
                          : '¿Cerrar sesión de ${user.nickname}?',
                      confirmLabel: 'SALIR',
                    );
                    if (ok && context.mounted) {
                      await state.logout();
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

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: p.cardAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.border, width: 1.6),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: PreviaTypography.mono(p.cardText, size: 19),
            ),
            Text(
              label,
              style: PreviaTypography.display(p.mutedText, size: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSwatchTile extends StatelessWidget {
  const _ThemeSwatchTile({
    required this.themeId,
    required this.swatchColor,
    required this.selected,
    required this.onTap,
  });

  final PreviaThemeId themeId;
  final Color swatchColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: selected ? p.primary.withValues(alpha: 0.25) : p.cardAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 2.6 : 1.8,
            ),
          ),
          child: Column(
            children: [
              Container(
                height: 28,
                decoration: BoxDecoration(
                  color: swatchColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: p.border, width: 1.8),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                themeId.label,
                style: PreviaTypography.display(p.cardText, size: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: PreviaTypography.body(p.cardText, size: 14, weight: FontWeight.w500),
            ),
          ),
          TactileSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PreviaTypography.display(p.cardText, size: 16),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.cardText),
          ],
        ),
      ),
    );
  }
}
