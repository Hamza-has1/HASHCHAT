import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/calls/screens/call_screen.dart';
import 'package:hashchat_supabase/features/calls/services/call_service.dart';

class IncomingCallScreen extends StatefulWidget {
  const IncomingCallScreen({
    super.key,
    required this.caller,
    required this.isVideo,
  });

  final PeerUser caller;
  final bool isVideo;

  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ringCtrl;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final callService = deps.callService;
    final liveCaller = deps.chatService.peerForUid(widget.caller.id) ?? widget.caller;

    return AnimatedBuilder(
      animation: callService,
      builder: (context, _) {
        if (callService.phase == CallPhase.idle && !_navigated) {
          _navigated = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
        }

        return PopScope(
          canPop: false,
          child: Scaffold(
            body: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.purplePrimary, AppColors.black],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 44),
                    Text(
                      widget.isVideo
                          ? 'INCOMING VIDEO CALL'
                          : 'INCOMING AUDIO CALL',
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.78),
                        letterSpacing: 1.8,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    AnimatedBuilder(
                      animation: _ringCtrl,
                      builder: (_, _) {
                        return Transform.scale(
                          scale: 1.0 + (_ringCtrl.value * 0.1),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.white.withValues(
                                  alpha: 0.4 + (_ringCtrl.value * 0.5),
                                ),
                                width: 3,
                              ),
                            ),
                            child: UserAvatar(
                              displayName: liveCaller.displayName,
                              colorHex: liveCaller.avatarColor,
                              radius: 60,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      liveCaller.displayName,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '@${liveCaller.handle}',
                      style: TextStyle(
                        color: AppColors.white.withValues(alpha: 0.78),
                        fontSize: 15,
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(44, 0, 44, 48),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => callService.rejectIncomingCall(),
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    color: AppColors.black,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.white,
                                      width: 1.8,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.call_end_rounded,
                                    color: AppColors.white,
                                    size: 30,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Decline',
                                style: TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () async {
                                  await callService.acceptIncomingCall();
                                  if (!context.mounted ||
                                      callService.phase == CallPhase.idle) {
                                    return;
                                  }
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => const CallScreen(),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    color: AppColors.purplePrimary,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.white,
                                      width: 1.8,
                                    ),
                                  ),
                                  child: Icon(
                                    widget.isVideo
                                        ? Icons.videocam_rounded
                                        : Icons.call_rounded,
                                    color: AppColors.white,
                                    size: 30,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Accept',
                                style: TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w600,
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
            ),
          ),
        );
      },
    );
  }
}
