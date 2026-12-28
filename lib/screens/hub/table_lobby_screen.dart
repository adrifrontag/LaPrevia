import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/models.dart';
import '../../services/sound_service.dart';
import '../../state/app_state.dart';
import '../../theme/previa_theme.dart';
import '../../widgets/ink_icons.dart';
import '../../widgets/online_room_strip.dart';
import '../../widgets/printed_cards.dart';
import '../../widgets/printed_dialogs.dart';
import '../../widgets/tactile_controls.dart';

class TableLobbyScreen extends StatelessWidget {
  const TableLobbyScreen({super.key});

  String _shareUrl(String code) {
    final base = Uri.base;
    if (base.scheme == 'http' || base.scheme == 'https') {
      return '${base.origin}/?mesa=$code';
    }
    return 'https://laprevia.app/?mesa=$code';
  }

  Future<void> _copyCode(BuildContext context, GameTable table) async {
    final state = context.read<AppState>();
    final link = _shareUrl(table.code);
    await Clipboard.setData(ClipboardData(text: '${table.code} · $link'));
    SoundService.instance.play(PreviaSfx.tap);
    state.showToast('Código ${table.code} y enlace copiados');
  }

  Future<void> _shareTable(BuildContext context, GameTable table) async {
    final state = context.read<AppState>();
    final link = _shareUrl(table.code);
    final text = 'Únete a mi mesa "${table.name}" en LA PREVIA. Código: ${table.code}\n$link';
    try {
      await Share.share(text, subject: 'Mesa ${table.code} — LA PREVIA');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      state.showToast('Invitación copiada al portapapeles');
    }
  }

  Future<void> _showInviteLocalModal(BuildContext context) async {
    final nickCtrl = TextEditingController();
    AvatarId selectedAvatar = AvatarId.mug;
    String? error;

    await showPrintedSheetDialog<void>(
      context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final p = PreviaThemeScope.of(ctx);
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const StarTitle(text: 'AGREGAR AMIGO', fontSize: 23),
                  const SizedBox(height: 12),
                  TactileInput(
                    label: 'NOMBRE O APODO',
                    controller: nickCtrl,
                    hintText: 'Ej. Sofi',
                    errorText: error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'ELIGE SU FICHA',
                    style: PreviaTypography.display(p.cardText, size: 14),
                  ),
                  const SizedBox(height: 8),
                  AvatarCoasterPicker(
                    selected: selectedAvatar,
                    onSelected: (a) => setModalState(() => selectedAvatar = a),
                    coasterSize: 46,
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
                          onPressed: () {
                            FocusScope.of(ctx).unfocus();
                            Navigator.of(ctx).pop();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TactileButton(
                          label: 'AGREGAR',
                          variant: TactileVariant.primary,
                          height: 44,
                          fontSize: 16,
                          onPressed: () async {
                            final err = await context.read<AppState>().addLocalPlayer(
                                  nickname: nickCtrl.text,
                                  avatarId: selectedAvatar,
                                );
                            if (err != null) {
                              setModalState(() => error = err);
                            } else if (ctx.mounted) {
                              FocusScope.of(ctx).unfocus();
                              Navigator.of(ctx).pop();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    Future.delayed(const Duration(milliseconds: 300), nickCtrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    final user = state.currentUser;

    if (table == null) return const SizedBox.shrink();

    final isHost = user != null && table.hostId == user.id;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          children: [
            // Ticket header with QR
            NotchedTicketCard(
              scallopSides: true,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              table.name.toUpperCase(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: PreviaTypography.display(p.cardText, size: 22),
                            ),
                            const SizedBox(height: 2),
                            if (table.mode == TableMode.online)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  table.code,
                                  style: PreviaTypography.mono(
                                    p.cardText,
                                    size: 38,
                                    letterSpacing: 2.5,
                                  ),
                                ),
                              )
                            else
                              Text(
                                '1 CELULAR · PASEN EL TELÉFONO',
                                style: PreviaTypography.body(
                                  p.mutedText,
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                StampBadge(
                                  label: table.intensity.label,
                                  backgroundColor: p.cardAlt,
                                  textColor: p.cardText,
                                  fontSize: 10,
                                ),
                                StampBadge(
                                  label: table.mode.label,
                                  backgroundColor: table.mode == TableMode.online
                                      ? p.success
                                      : p.primary,
                                  textColor: table.mode == TableMode.online
                                      ? p.successInk
                                      : p.primaryInk,
                                  fontSize: 10,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (table.mode == TableMode.online) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: p.paperProp,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: p.border, width: 2),
                          ),
                          child: QrImageView(
                            data: _shareUrl(table.code),
                            version: QrVersions.auto,
                            size: 86,
                            backgroundColor: p.paperProp,
                            eyeStyle: QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: p.propInk,
                            ),
                            dataModuleStyle: QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: p.propInk,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  TactileSegmented<TableMode>(
                    options: const [
                      (value: TableMode.local, label: 'LOCAL · 1 CEL'),
                      (value: TableMode.online, label: 'ONLINE + CÁMARA'),
                    ],
                    selected: table.mode,
                    activeColor: table.mode == TableMode.online ? p.success : p.primary,
                    activeTextColor:
                        table.mode == TableMode.online ? p.successInk : p.primaryInk,
                    onSelected: (m) => state.setTableMode(m),
                  ),
                  if (table.mode == TableMode.online) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TactileButton(
                            label: 'COPIAR',
                            variant: TactileVariant.secondary,
                            height: 38,
                            fontSize: 15,
                            leading: Icon(Icons.copy_rounded, size: 16, color: p.cardText),
                            onPressed: () => _copyCode(context, table),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TactileButton(
                            label: 'COMPARTIR',
                            variant: TactileVariant.secondary,
                            height: 38,
                            fontSize: 15,
                            leading: Icon(Icons.ios_share_rounded, size: 16, color: p.cardText),
                            onPressed: () => _shareTable(context, table),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            if (table.mode == TableMode.online) ...[
              const OnlineRoomStrip(),
              const SizedBox(height: 14),
            ],

            // Players Card
            TactileCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'JUGADORES (${table.players.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PreviaTypography.display(p.cardText, size: 22),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StampBadge(
                        label: '${table.players.length}',
                        backgroundColor: p.cardAlt,
                        textColor: p.cardText,
                        mono: true,
                        fontSize: 13,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...table.players.map((player) {
                    final isCurrentTurn = table.activeTurnPlayerId == player.id;
                    return Container(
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
                          AvatarCoaster(
                            avatarId: player.avatarId,
                            size: 38,
                            selected: isCurrentTurn,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  player.nickname,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: PreviaTypography.body(
                                    p.cardText,
                                    size: 15,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                if (table.trackDrinks)
                                  Text(
                                    '${player.score} pts · ${player.drinks} tragos',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PreviaTypography.body(p.mutedText, size: 11.5),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            flex: 0,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 165),
                              child: Wrap(
                                spacing: 5,
                                runSpacing: 4,
                                alignment: WrapAlignment.end,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (isHost)
                                    GestureDetector(
                                      onTap: () => state.setTurnPlayer(player.id),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isCurrentTurn ? p.primary : p.cardAlt,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: p.border, width: 1.4),
                                        ),
                                        child: Text(
                                          isCurrentTurn ? 'TURNO' : 'DAR TURNO',
                                          style: PreviaTypography.display(
                                            isCurrentTurn ? p.primaryInk : p.mutedText,
                                            size: 10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  GestureDetector(
                                    onTap: player.isHost
                                        ? null
                                        : () => state.togglePlayerReady(player.id),
                                    child: StampBadge(
                                      label: player.isHost
                                          ? 'ANFITRIÓN'
                                          : (player.ready ? 'LISTO' : 'ESPERA'),
                                      backgroundColor: player.isHost
                                          ? p.primary
                                          : (player.ready ? p.success : p.cardAlt),
                                      textColor: player.isHost
                                          ? p.primaryInk
                                          : (player.ready ? p.successInk : p.mutedText),
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  if (isHost && !player.isHost)
                                    GestureDetector(
                                      onTap: () async {
                                        final ok = await showPrintedConfirm(
                                          context,
                                          title: 'RETIRAR JUGADOR',
                                          message: '¿Sacar a ${player.nickname} de esta mesa?',
                                          confirmLabel: 'SACAR',
                                        );
                                        if (ok && context.mounted) {
                                          state.kickPlayer(player.id);
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: p.cardAlt,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: p.border, width: 1.4),
                                        ),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                          color: p.danger,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  if (table.players.length == 1) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: p.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: p.border, width: 1.5),
                      ),
                      child: Text(
                        table.mode == TableMode.online
                            ? 'Siguiente paso: comparte el código o QR para que se unan desde sus celulares.'
                            : 'Siguiente paso: agrega los nombres de tus amigos abajo.',
                        textAlign: TextAlign.center,
                        style: PreviaTypography.body(
                          p.cardText,
                          size: 12,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (table.mode == TableMode.local) ...[
                    GestureDetector(
                      onTap: () => _showInviteLocalModal(context),
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: p.cardAlt.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: p.border, width: 2.0),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '+ AGREGAR JUGADOR LOCAL',
                          style: PreviaTypography.display(p.cardText, size: 17),
                        ),
                      ),
                    ),
                  ] else ...[
                    GestureDetector(
                      onTap: () => _copyCode(context, table),
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: p.cardAlt.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: p.border, width: 2.0),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'COPIAR CÓDIGO / QR (${table.code})',
                          style: PreviaTypography.display(p.cardText, size: 16),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (table.mode == TableMode.online && !isHost)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: p.primary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border, width: 2),
                      ),
                      child: Text(
                        'ESPERANDO AL ANFITRIÓN · Entrarás al juego automáticamente cuando él lo elija.',
                        textAlign: TextAlign.center,
                        style: PreviaTypography.display(p.primaryInk, size: 13.5),
                      ),
                    )
                  else ...[
                    TactileButton(
                      label: 'ELEGIR JUEGO',
                      variant: TactileVariant.primary,
                      onPressed: () => state.setTab(AppTab.juegos),
                    ),
                    const SizedBox(height: 10),
                    TactileButton(
                      label: 'EMPEZAR RÁPIDO (CACHO)',
                      variant: TactileVariant.secondary,
                      onPressed: () {
                        final target = table.currentGame ?? GameId.cacho;
                        state.launchGame(target);
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 8,
                    spacing: 12,
                    children: [
                      GestureDetector(
                        onTap: state.openSummary,
                        child: Text(
                          'VER TABLA DE LA NOCHE',
                          style: PreviaTypography.display(p.cardText, size: 14)
                              .copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                      GestureDetector(
                        onTap: state.leaveActiveTableView,
                        child: Text(
                          'CAMBIAR O CREAR MESA',
                          style: PreviaTypography.display(p.mutedText, size: 13.5)
                              .copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
