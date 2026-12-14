import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/calls/services/call_service.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  bool _popped = false;
  bool _screenSharing = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final callService = AppScope.of(context).callService;

    return AnimatedBuilder(
      animation: callService,
      builder: (context, _) {
        if (callService.phase == CallPhase.idle && !_popped) {
          _popped = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
        }

        final peer = callService.activePeer;
        final isVideo = callService.isVideo;
        final statusLabel = switch (callService.phase) {
          CallPhase.outgoingRinging => 'Calling...',
          CallPhase.incomingRinging => 'Ringing...',
          CallPhase.connecting => 'Connecting...',
          CallPhase.connected => _formatDuration(callService.durationSeconds),
          CallPhase.idle => 'Call ended',
        };

        return PopScope(
          canPop: false,
          child: Scaffold(
            backgroundColor: AppColors.black,
            body: Stack(
              fit: StackFit.expand,
              children: [
                if (isVideo && callService.remoteRenderer.srcObject != null)
                  RTCVideoView(
                    callService.remoteRenderer,
                    objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                  )
                else
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.purpleDeep,
                          AppColors.darkBackground,
                          AppColors.black,
                        ],
                      ),
                    ),
                  ),

                if (isVideo &&
                    callService.cameraEnabled &&
                    callService.localRenderer.srcObject != null)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 16,
                    right: 16,
                    child: Container(
                      width: 112,
                      height: 158,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppColors.black,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.white, width: 1.5),
                      ),
                      child: RTCVideoView(
                        callService.localRenderer,
                        mirror: true,
                        objectFit:
                            RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      ),
                    ),
                  ),

                SafeArea(
                  child: Column(
                    children: [
                      const SizedBox(height: 28),
                      if (!isVideo || callService.phase != CallPhase.connected) ...[
                        const Spacer(),
                        if (peer != null)
                          AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, _) {
                              final scale = 1.0 + (_pulseCtrl.value * 0.08);
                              return Transform.scale(
                                scale: callService.phase == CallPhase.connected
                                    ? 1.0
                                    : scale,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.white.withValues(
                                        alpha: 0.35 + (_pulseCtrl.value * 0.4),
                                      ),
                                      width: 2.5,
                                    ),
                                  ),
                                  child: UserAvatar(
                                    displayName: peer.displayName,
                                    colorHex: peer.avatarColor,
                                    radius: 54,
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 20),
                      ] else ...[
                        Align(
                          alignment: Alignment.topLeft,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  peer?.displayName ?? 'HashChat Call',
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  statusLabel,
                                  style: TextStyle(
                                    color:
                                        AppColors.white.withValues(alpha: 0.8),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],

                      if (!isVideo || callService.phase != CallPhase.connected) ...[
                        Text(
                          peer?.displayName ?? 'HashChat Call',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isVideo
                              ? 'Video Call · $statusLabel'
                              : 'Audio Call · $statusLabel',
                          style: TextStyle(
                            color: AppColors.white.withValues(alpha: 0.82),
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                      ],

                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 26),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceEvenly,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _CallBtn(
                              icon: callService.micMuted
                                  ? Icons.mic_off_rounded
                                  : Icons.mic_rounded,
                              label: callService.micMuted ? 'Unmute' : 'Mute',
                              active: callService.micMuted,
                              onTap: callService.toggleMic,
                            ),
                            _CallBtn(
                              icon: callService.speakerOn
                                  ? Icons.volume_up_rounded
                                  : Icons.hearing_rounded,
                              label: 'Speaker',
                              active: callService.speakerOn,
                              onTap: callService.toggleSpeaker,
                            ),
                            _CallBtn(
                              icon: _screenSharing
                                  ? Icons.stop_screen_share_rounded
                                  : Icons.screen_share_rounded,
                              label: _screenSharing ? 'Stop Share' : 'Share',
                              active: _screenSharing,
                              onTap: () {
                                setState(() => _screenSharing = !_screenSharing);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      _screenSharing
                                          ? 'Screen sharing active'
                                          : 'Screen sharing stopped',
                                    ),
                                  ),
                                );
                              },
                            ),
                            _CallBtn(
                              icon: Icons.group_add_rounded,
                              label: 'Add',
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Connect a backend signaling server to add group participants',
                                    ),
                                  ),
                                );
                              },
                            ),
                            _CallBtn(
                              icon: Icons.picture_in_picture_alt_rounded,
                              label: 'PiP',
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Picture-in-Picture mode minimized'),
                                  ),
                                );
                                if (Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop();
                                }
                              },
                            ),
                            if (isVideo) ...[
                              _CallBtn(
                                icon: callService.cameraEnabled
                                    ? Icons.videocam_rounded
                                    : Icons.videocam_off_rounded,
                                label: 'Camera',
                                active: !callService.cameraEnabled,
                                onTap: callService.toggleCamera,
                              ),
                              _CallBtn(
                                icon: Icons.cameraswitch_rounded,
                                label: 'Flip',
                                onTap: callService.switchCamera,
                              ),
                            ],
                            _CallBtn(
                              icon: Icons.call_end_rounded,
                              label: 'End',
                              isEndCall: true,
                              onTap: () => callService.endCall(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CallBtn extends StatelessWidget {
  const _CallBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.isEndCall = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool isEndCall;

  @override
  Widget build(BuildContext context) {
    final bg = isEndCall
        ? AppColors.purplePrimary
        : (active
            ? AppColors.white
            : AppColors.white.withValues(alpha: 0.14));
    final fg = isEndCall
        ? AppColors.white
        : (active ? AppColors.black : AppColors.white);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: isEndCall
                  ? Border.all(color: AppColors.white, width: 1.5)
                  : null,
            ),
            child: Icon(icon, color: fg, size: 24),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: AppColors.white.withValues(alpha: 0.85),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
