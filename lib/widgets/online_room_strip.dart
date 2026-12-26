import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/camera_service.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/previa_theme.dart';
import 'ink_icons.dart';
import 'printed_cards.dart';
import 'tactile_controls.dart';

/// Tira de video nativa integrada DENTRO de la app (lobby y juegos).
/// Usa [NativeCameraService] para renderizar tu cámara en vivo dentro
/// del recuadro del jugador sin abrir ventanas externas del navegador.
class OnlineRoomStrip extends StatelessWidget {
  const OnlineRoomStrip({
    super.key,
    this.compact = false,
  });

  final bool compact;

  Future<void> _toggleCamera(
    BuildContext context,
    AppState state,
    Player myPlayer,
  ) async {
    final cam = NativeCameraService.instance;
    SoundService.instance.play(PreviaSfx.tap);

    if (myPlayer.cameraOn || cam.isEnabled) {
      await cam.disable();
      if (myPlayer.cameraOn) {
        await state.togglePlayerCamera(myPlayer.id);
      }
      return;
    }

    final ok = await cam.enable(preferFront: true);
    if (!myPlayer.cameraOn && ok) {
      await state.togglePlayerCamera(myPlayer.id);
    } else if (!ok) {
      final err = cam.error ?? 'No se pudo activar la cámara.';
      state.showToast(err, isError: true);
    }
  }

  Future<void> _copyInvite(BuildContext context, GameTable table) async {
    final state = context.read<AppState>();
    await Clipboard.setData(
      ClipboardData(
        text: 'Únete a mi mesa "${table.name}" en LA PREVIA · Código: ${table.code}',
      ),
    );
    SoundService.instance.play(PreviaSfx.tap);
    state.showToast('Código ${table.code} copiado para invitar');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);
    final table = state.activeTable;
    final user = state.currentUser;

    if (table == null || table.mode != TableMode.online) {
      return const SizedBox.shrink();
    }

    final myPlayer = table.players.firstWhere(
      (pl) => pl.id == user?.id,
      orElse: () => table.players.isNotEmpty
          ? table.players.first
          : const Player(id: 'me', nickname: 'Tú', avatarId: AvatarId.dice),
    );

    return ListenableBuilder(
      listenable: NativeCameraService.instance,
      builder: (context, _) {
        final cam = NativeCameraService.instance;
        final showLive = cam.isReady && myPlayer.cameraOn;

        if (compact) {
          return _buildCompactInGameBar(context, state, p, table, myPlayer, cam, showLive);
        }
        return _buildLobbyVideoCard(context, state, p, table, myPlayer, cam, showLive);
      },
    );
  }

  Widget _buildCompactInGameBar(
    BuildContext context,
    AppState state,
    PreviaPalette p,
    GameTable table,
    Player myPlayer,
    NativeCameraService cam,
    bool showLive,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.border, width: 2.2),
        boxShadow: [
          BoxShadow(color: p.shadow, offset: const Offset(2, 2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tira horizontal de cámaras embebidas dentro del juego
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: table.players.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final pl = table.players[idx];
                final isMe = pl.id == myPlayer.id;
                return _PlayerVideoTile(
                  player: pl,
                  width: 72,
                  height: 78,
                  isLiveLocal: isMe && showLive,
                  cameraController: isMe && showLive ? cam.controller : null,
                  isTurn: table.activeTurnPlayerId == pl.id,
                  onTap: isMe ? () => _toggleCamera(context, state, myPlayer) : null,
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.success,
                  border: Border.all(color: p.border, width: 1.2),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'SALA ${table.code} · EN VIVO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PreviaTypography.display(p.cardText, size: 13),
                ),
              ),
              if (showLive && cam.canSwitchCamera) ...[
                _MiniIconToggle(
                  icon: Icons.cameraswitch_rounded,
                  active: false,
                  onTap: cam.switchCamera,
                ),
                const SizedBox(width: 6),
              ],
              _MiniIconToggle(
                icon: myPlayer.cameraOn
                    ? Icons.videocam_rounded
                    : Icons.videocam_off_rounded,
                active: myPlayer.cameraOn,
                onTap: () => _toggleCamera(context, state, myPlayer),
              ),
              const SizedBox(width: 6),
              _MiniIconToggle(
                icon: myPlayer.micOn
                    ? Icons.mic_rounded
                    : Icons.mic_off_rounded,
                active: myPlayer.micOn,
                onTap: () => state.togglePlayerMic(myPlayer.id),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLobbyVideoCard(
    BuildContext context,
    AppState state,
    PreviaPalette p,
    GameTable table,
    Player myPlayer,
    NativeCameraService cam,
    bool showLive,
  ) {
    return TactileCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.success,
                  border: Border.all(color: p.border, width: 1.4),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'CÁMARAS EN LA MESA',
                  style: PreviaTypography.display(p.cardText, size: 18),
                ),
              ),
              StampBadge(
                label: 'INTEGRADA',
                backgroundColor: p.success,
                textColor: p.successInk,
                fontSize: 10,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Tu cámara aparece aquí mismo y se mantiene visible dentro del juego, sin salir de la app.',
            style: PreviaTypography.body(p.mutedText, size: 12.2),
          ),
          if (cam.error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: p.danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.danger, width: 1.6),
              ),
              child: Text(
                cam.error!,
                style: PreviaTypography.body(
                  p.danger,
                  size: 12,
                  weight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: table.players.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final pl = table.players[idx];
                final isMe = pl.id == myPlayer.id;
                return _PlayerVideoTile(
                  player: pl,
                  width: 98,
                  height: 124,
                  isLiveLocal: isMe && showLive,
                  cameraController: isMe && showLive ? cam.controller : null,
                  isTurn: table.activeTurnPlayerId == pl.id,
                  onTap: isMe ? () => _toggleCamera(context, state, myPlayer) : null,
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  label: cam.isBusy
                      ? 'INICIANDO...'
                      : (myPlayer.cameraOn ? 'APAGAR CÁMARA' : 'PRENDER CÁMARA'),
                  variant: myPlayer.cameraOn
                      ? TactileVariant.success
                      : TactileVariant.primary,
                  height: 40,
                  fontSize: 13.5,
                  disabled: cam.isBusy,
                  leading: Icon(
                    myPlayer.cameraOn
                        ? Icons.videocam_rounded
                        : Icons.videocam_off_rounded,
                    size: 16,
                    color: myPlayer.cameraOn ? p.successInk : p.primaryInk,
                  ),
                  onPressed: () => _toggleCamera(context, state, myPlayer),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TactileButton(
                  label: myPlayer.micOn ? 'MIC: ON' : 'MIC: OFF',
                  variant: myPlayer.micOn
                      ? TactileVariant.success
                      : TactileVariant.secondary,
                  height: 40,
                  fontSize: 13.5,
                  leading: Icon(
                    myPlayer.micOn
                        ? Icons.mic_rounded
                        : Icons.mic_off_rounded,
                    size: 16,
                    color: myPlayer.micOn ? p.successInk : p.cardText,
                  ),
                  onPressed: () => state.togglePlayerMic(myPlayer.id),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (showLive && cam.canSwitchCamera) ...[
                Expanded(
                  child: TactileButton(
                    label: 'GIRAR CÁMARA',
                    variant: TactileVariant.secondary,
                    height: 38,
                    fontSize: 13.5,
                    leading: Icon(
                      Icons.cameraswitch_rounded,
                      size: 16,
                      color: p.cardText,
                    ),
                    onPressed: cam.switchCamera,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: TactileButton(
                  label: 'COPIAR CÓDIGO (${table.code})',
                  variant: TactileVariant.secondary,
                  height: 38,
                  fontSize: 13.5,
                  onPressed: () => _copyInvite(context, table),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayerVideoTile extends StatelessWidget {
  const _PlayerVideoTile({
    required this.player,
    required this.width,
    required this.height,
    required this.isLiveLocal,
    required this.cameraController,
    required this.isTurn,
    this.onTap,
  });

  final Player player;
  final double width;
  final double height;
  final bool isLiveLocal;
  final CameraController? cameraController;
  final bool isTurn;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final borderColor = isTurn ? p.primary : (player.cameraOn ? p.success : p.border);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: p.cardAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: borderColor,
            width: isTurn || isLiveLocal ? 2.5 : 1.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isLiveLocal && cameraController != null)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: cameraController!.value.previewSize?.height ?? width,
                  height: cameraController!.value.previewSize?.width ?? height,
                  child: CameraPreview(cameraController!),
                ),
              )
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: AvatarCoaster(
                    avatarId: player.avatarId,
                    size: width < 82 ? 36 : 48,
                  ),
                ),
              ),

            // Bottom name tag
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                color: p.ink.withValues(alpha: 0.78),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        player.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PreviaTypography.body(
                          p.paperProp,
                          size: width < 82 ? 10 : 11.5,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Camera / Mic status dot
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: player.cameraOn ? p.success : p.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.border, width: 1.2),
                ),
                child: Icon(
                  player.cameraOn
                      ? Icons.videocam_rounded
                      : Icons.videocam_off_rounded,
                  size: width < 82 ? 10 : 12,
                  color: player.cameraOn ? p.successInk : p.mutedText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniIconToggle extends StatelessWidget {
  const _MiniIconToggle({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 28,
        decoration: BoxDecoration(
          color: active ? p.success : p.cardAlt,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: p.border, width: 1.5),
        ),
        child: Icon(
          icon,
          size: 16,
          color: active ? p.successInk : p.mutedText,
        ),
      ),
    );
  }
}
