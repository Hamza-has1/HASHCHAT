import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/calls/models/call_models.dart';
import 'package:hashchat_supabase/features/calls/screens/call_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/search_users_screen.dart';

class CallsHistoryScreen extends StatelessWidget {
  const CallsHistoryScreen({super.key});

  String _formatDuration(int sec) {
    if (sec <= 0) return '';
    final m = sec ~/ 60;
    final s = sec % 60;
    return m > 0 ? '${m}m ${s}s' : '${s}s';
  }

  Future<void> _callBack(BuildContext context, CallRecord rec) async {
    final deps = AppScope.of(context);
    final peer = PeerUser(
      id: rec.peerId,
      handle: rec.peerHandle,
      displayName: rec.peerName,
      about: '',
      avatarColor: rec.peerAvatarColor,
    );
    final started = await deps.callService.startCall(
      peer: peer,
      conversationId: rec.conversationId,
      isVideo: rec.isVideo,
    );
    if (!context.mounted) return;
    if (started) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CallScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deps.callService.lastError ?? 'Unable to start call',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: deps.callService,
      builder: (context, _) {
        final items = deps.callService.history;
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: LuxuryCard(
                  gilded: true,
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const LuxuryIconBadge(
                        icon: Icons.call_rounded,
                        gold: true,
                        size: 62,
                        iconSize: 28,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'No recent calls',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 17,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Start a crystal-clear HD audio or video call from any chat.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 22),
                      LuxuryButton(
                        label: 'Find User to Call',
                        icon: Icons.person_search_rounded,
                        height: 48,
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SearchUsersScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 96),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final rec = items[index];
            final timeStr = DateFormat('dd MMM, HH:mm').format(rec.startedAt);
            final durStr = _formatDuration(rec.durationSeconds);
            final dirIcon = rec.isOutgoing
                ? Icons.call_made_rounded
                : (rec.status == CallStatus.missed
                    ? Icons.call_missed_rounded
                    : Icons.call_received_rounded);
            final statusText = rec.status == CallStatus.missed
                ? 'Missed'
                : (rec.status == CallStatus.declined
                    ? 'Declined'
                    : (rec.isOutgoing ? 'Outgoing' : 'Incoming'));

            return LuxuryCard(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                leading: UserAvatar(
                  displayName: rec.peerName,
                  colorHex: rec.peerAvatarColor,
                  radius: 23,
                ),
                title: Text(
                  rec.peerName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Row(
                  children: [
                    Icon(
                      dirIcon,
                      size: 14,
                      color: rec.status == CallStatus.missed
                          ? AppColors.danger
                          : AppColors.purpleSoft,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        durStr.isEmpty
                            ? '$statusText · $timeStr'
                            : '$statusText ($durStr) · $timeStr',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: rec.isVideo ? 'Video call back' : 'Audio call back',
                  onPressed: () => _callBack(context, rec),
                  icon: LuxuryIconBadge(
                    icon: rec.isVideo
                        ? Icons.videocam_rounded
                        : Icons.call_rounded,
                    gold: true,
                    size: 36,
                    iconSize: 18,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
