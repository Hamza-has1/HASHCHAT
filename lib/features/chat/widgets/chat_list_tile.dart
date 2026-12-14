import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/chat/models/conversation_model.dart';
import 'package:hashchat_supabase/features/chat/widgets/message_status_ticks.dart';

class ChatListTile extends StatelessWidget {
  const ChatListTile({
    super.key,
    required this.conversation,
    required this.myUserId,
    required this.onTap,
    this.onLongPress,
  });

  final ConversationModel conversation;
  final String myUserId;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final peer = conversation.peer;
    final displayName = AppScope.of(context).settingsService.displayNameFor(peer);
    final draft = AppScope.of(context).chatService.draftFor(conversation.id);
    final last = conversation.lastMessage;
    final now = DateTime.now();
    final sameDay = conversation.lastMessageAt.year == now.year &&
        conversation.lastMessageAt.month == now.month &&
        conversation.lastMessageAt.day == now.day;
    final timeStr = sameDay
        ? DateFormat('HH:mm').format(conversation.lastMessageAt)
        : DateFormat('dd/MM').format(conversation.lastMessageAt);

    final cardColor = isDark
        ? AppColors.darkCard
        : AppColors.lightCard;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.black : AppColors.purplePrimary)
                .withValues(alpha: isDark ? 0.30 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
        onTap: onTap,
        onLongPress: onLongPress,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        visualDensity: VisualDensity.compact,
        leading: UserAvatar(
          displayName: displayName,
          colorHex: peer.avatarColor,
          radius: 22,
          showOnlineDot: true,
          isOnline: peer.isOnline,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
            if (conversation.isFavorite)
              const Padding(
                padding: EdgeInsets.only(right: 5),
                child: Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: AppColors.purpleBright,
                ),
              ),
            Text(
              timeStr,
              style: TextStyle(
                fontSize: 11.5,
                color: conversation.unreadCount > 0
                    ? (isDark
                        ? AppColors.purpleSoft
                        : AppColors.purplePrimary)
                    : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary),
                fontWeight: conversation.unreadCount > 0
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(
            children: [
              if (draft.isEmpty &&
                  last != null &&
                  last.senderId == myUserId &&
                  !last.deletedForEveryone) ...[
                MessageStatusTicks(
                  isPending: last.isPending,
                  isDelivered: last.isDelivered,
                  isRead: last.isRead,
                  onDarkBubble: isDark,
                ),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: draft.isNotEmpty
                    ? Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Draft: ',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.purpleSoft
                                    : AppColors.purplePrimary,
                              ),
                            ),
                            TextSpan(
                              text: draft,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : Text(
                        last?.listPreviewText ?? 'No messages yet',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
              ),
              if (conversation.unreadCount > 0)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.purpleBright.withValues(alpha: 0.32),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Text(
                    '${conversation.unreadCount}',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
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
