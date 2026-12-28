import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/sound_service.dart';
import '../services/webrtc_service.dart';
import '../state/app_state.dart';
import '../theme/previa_theme.dart';
import 'ink_icons.dart';
import 'printed_cards.dart';
import 'tactile_controls.dart';

/// Tira de video WebRTC integrada DENTRO de la app (lobby y juegos).
/// Muestra tu cámara local y la cámara en vivo de los demás jugadores.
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
    final rtc = WebRtcRoomService.instance;
    SoundService.instance.play(PreviaSfx.tap);

    final targetOn = !rtc.cameraEnabled;
    final ok = await rtc.setMedia(
      camera: targetOn,
      mic: targetOn ? true : rtc.micEnabled,
    );
    if (ok) {
      if (myPlayer.cameraOn != targetOn) {
        await state.togglePlayerCamera(myPlayer.id);
      }
      if (targetOn && !myPlayer.micOn) {
        await state.togglePlayerMic(myPlayer.id);
      }
    } else {
      state.showToast(
        rtc.error ?? 'No se pudo activar la cámara.',
        isError: true,
      );
    }
  }

  Future<void> _toggleMic(AppState state, Player myPlayer) async {
    final rtc = WebRtcRoomService.instance;
    SoundService.instance.play(PreviaSfx.tap);
    final ok = await rtc.toggleMic();
    if (ok) {
      await state.togglePlayerMic(myPlayer.id);
    } else {
      state.showToast(
        rtc.error ?? 'No se pudo activar el micrófono.',
        isError: true,
      );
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
      listenable: WebRtcRoomService.instance,
      builder: (context, _) {
        final rtc = WebRtcRoomService.instance;
        final showLocal = rtc.localRenderer != null && rtc.cameraEnabled;

        if (compact) {
          return _buildCompactInGameBar(context, state, p, table, myPlayer, rtc, showLocal);
        }
        return _buildLobbyVideoCard(context, state, p, table, myPlayer, rtc, showLocal);
      },
    );
  }

  Widget _buildCompactInGameBar(
    BuildContext context,
    AppState state,
    PreviaPalette p,
    GameTable table,
    Player myPlayer,
    WebRtcRoomService rtc,
    bool showLocal,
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
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: table.players.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final pl = table.players[idx];
                final isMe = pl.id == myPlayer.id;
                final renderer = isMe
                    ? (showLocal ? rtc.localRenderer : null)
                    : rtc.remoteRendererFor(pl.id);
                return _PlayerVideoTile(
                  player: pl,
                  width: 74,
                  height: 82,
                  renderer: renderer,
                  mirror: isMe,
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
              if (showLocal) ...[
                _MiniIconToggle(
                  icon: Icons.cameraswitch_rounded,
                  active: false,
                  onTap: rtc.switchCamera,
                ),
                const SizedBox(width: 6),
              ],
              _MiniIconToggle(
                icon: rtc.cameraEnabled
                    ? Icons.videocam_rounded
                    : Icons.videocam_off_rounded,
                active: rtc.cameraEnabled,
                onTap: () => _toggleCamera(context, state, myPlayer),
              ),
              const SizedBox(width: 6),
              _MiniIconToggle(
                icon: rtc.micEnabled
                    ? Icons.mic_rounded
                    : Icons.mic_off_rounded,
                active: rtc.micEnabled,
                onTap: () => _toggleMic(state, myPlayer),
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
    WebRtcRoomService rtc,
    bool showLocal,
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
                  'CÁMARAS EN VIVO',
                  style: PreviaTypography.display(p.cardText, size: 18),
                ),
              ),
              StampBadge(
                label: 'EN LA APP',
                backgroundColor: p.success,
                textColor: p.successInk,
                fontSize: 10,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            'Prende tu cámara para verte con tus amigos aquí mismo mientras juegan.',
            style: PreviaTypography.body(p.mutedText, size: 12.2),
          ),
          if (rtc.error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: p.danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: p.danger, width: 1.6),
              ),
              child: Text(
                rtc.error!,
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
            height: 128,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: table.players.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final pl = table.players[idx];
                final isMe = pl.id == myPlayer.id;
                final renderer = isMe
                    ? (showLocal ? rtc.localRenderer : null)
                    : rtc.remoteRendererFor(pl.id);
                return _PlayerVideoTile(
                  player: pl,
                  width: 100,
                  height: 128,
                  renderer: renderer,
                  mirror: isMe,
                  isTurn: table.activeTurnPlayerId == pl.id,
                  onTap: isMe ? () => _toggleCamera(context, state, myPlayer) : null,
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TactileButton(
                  label: rtc.isBusy
                      ? 'INICIANDO...'
                      : (rtc.cameraEnabled ? 'APAGAR CÁMARA' : 'PRENDER CÁMARA'),
                  variant: rtc.cameraEnabled
                      ? TactileVariant.success
                      : TactileVariant.primary,
                  height: 40,
                  fontSize: 13.5,
                  disabled: rtc.isBusy,
                  leading: Icon(
                    rtc.cameraEnabled
                        ? Icons.videocam_rounded
                        : Icons.videocam_off_rounded,
                    size: 16,
                    color: rtc.cameraEnabled ? p.successInk : p.primaryInk,
                  ),
                  onPressed: () => _toggleCamera(context, state, myPlayer),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TactileButton(
                  label: rtc.micEnabled ? 'MIC: ON' : 'MIC: OFF',
                  variant: rtc.micEnabled
                      ? TactileVariant.success
                      : TactileVariant.secondary,
                  height: 40,
                  fontSize: 13.5,
                  leading: Icon(
                    rtc.micEnabled
                        ? Icons.mic_rounded
                        : Icons.mic_off_rounded,
                    size: 16,
                    color: rtc.micEnabled ? p.successInk : p.cardText,
                  ),
                  onPressed: () => _toggleMic(state, myPlayer),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (showLocal) ...[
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
                    onPressed: rtc.switchCamera,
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
    required this.renderer,
    required this.mirror,
    required this.isTurn,
    this.onTap,
  });

  final Player player;
  final double width;
  final double height;
  final RTCVideoRenderer? renderer;
  final bool mirror;
  final bool isTurn;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = PreviaThemeScope.of(context);
    final hasVideo = renderer != null && renderer!.srcObject != null;
    final borderColor = isTurn ? p.primary : (hasVideo || player.cameraOn ? p.success : p.border);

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
            width: isTurn || hasVideo ? 2.5 : 1.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasVideo)
              RTCVideoView(
                renderer!,
                mirror: mirror,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              )
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AvatarCoaster(
                        avatarId: player.avatarId,
                        size: width < 82 ? 34 : 46,
                      ),
                      if (player.cameraOn) ...[
                        const SizedBox(height: 3),
                        Text(
                          'EN VIVO',
                          style: PreviaTypography.mono(p.success, size: 8.5),
                        ),
                      ],
                    ],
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

            // Camera status dot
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
