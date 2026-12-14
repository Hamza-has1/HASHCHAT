import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';
import 'package:hashchat_supabase/features/chat/widgets/emoji_sticker_picker.dart';
import 'package:hashchat_supabase/features/chat/widgets/message_status_ticks.dart';
import 'package:hashchat_supabase/features/chat/widgets/voice_note_player.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.peerName,
    required this.fontScale,
    this.replyToMessage,
    this.onLongPress,
    this.onTap,
    this.onSwipeReply,
    this.onOpenMedia,
    this.onVotePoll,
    this.onTranscribeVoice,
    this.translatedText,
    this.isSelected = false,
    this.selectionMode = false,
  });

  final MessageModel message;
  final bool isMine;
  final String peerName;
  final double fontScale;
  final MessageModel? replyToMessage;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;
  final VoidCallback? onSwipeReply;
  final VoidCallback? onOpenMedia;
  final ValueChanged<int>? onVotePoll;
  final VoidCallback? onTranscribeVoice;
  final String? translatedText;
  final bool isSelected;
  final bool selectionMode;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bubbleColor = isMine
        ? AppColors.purplePrimary
        : (isDark
            ? AppColors.darkIncomingBubble
            : AppColors.lightIncomingBubble);
    final textColor = isMine
        ? AppColors.white
        : (isDark ? AppColors.white : AppColors.black);
    final metaColor = isMine
        ? AppColors.white.withValues(alpha: 0.78)
        : (isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary);

    final timeStr = DateFormat('HH:mm').format(message.createdAt);
    final reactionEntries = message.reactions.values.toList();
    final isVisualMedia = !message.deletedForEveryone &&
        !message.viewOnce &&
        (message.kind == MessageKind.image ||
            message.kind == MessageKind.video);

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 8),
          child: child,
        ),
      ),
      child: Dismissible(
        key: ValueKey('swipe_${message.clientMsgId}'),
        direction: DismissDirection.startToEnd,
        confirmDismiss: (_) async {
          onSwipeReply?.call();
          return false;
        },
        background: const Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.only(left: 16),
            child: Icon(Icons.reply_rounded, color: AppColors.purplePrimary),
          ),
        ),
        child: GestureDetector(
          onTap: selectionMode ? onTap : null,
          onLongPress: onLongPress,
          child: Container(
            color: isSelected
                ? AppColors.purpleBright.withValues(alpha: isDark ? 0.22 : 0.12)
                : Colors.transparent,
            child: Align(
              alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              child: Column(
                crossAxisAlignment:
                    isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (message.kind == MessageKind.sticker &&
                      !message.deletedForEveryone)
                    _StickerBubble(
                      message: message,
                      isMine: isMine,
                      isDark: isDark,
                      timeStr: timeStr,
                      metaColor: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    )
                  else
                    Container(
                      margin: EdgeInsets.only(
                        top: 2,
                        bottom: reactionEntries.isNotEmpty ? 2 : 2,
                        left: isMine ? 56 : 10,
                        right: isMine ? 10 : 56,
                      ),
                      padding: isVisualMedia
                          ? const EdgeInsets.fromLTRB(0, 0, 0, 5)
                          : const EdgeInsets.fromLTRB(13, 9, 11, 6),
                      decoration: BoxDecoration(
                        gradient:
                            isMine ? AppColors.outgoingBubbleGradient : null,
                        color: isMine ? null : bubbleColor,
                        boxShadow: [
                          BoxShadow(
                            color: isMine
                                ? AppColors.purplePrimary.withValues(
                                    alpha: isDark ? 0.30 : 0.18,
                                  )
                                : AppColors.black.withValues(
                                    alpha: isDark ? 0.26 : 0.05,
                                  ),
                            blurRadius: isMine ? 16 : 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(20),
                          topRight: const Radius.circular(20),
                          bottomLeft: Radius.circular(isMine ? 20 : 5),
                          bottomRight: Radius.circular(isMine ? 5 : 20),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (message.isForwarded && !message.deletedForEveryone)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.shortcut_rounded,
                                    size: 13,
                                    color: metaColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Forwarded',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontStyle: FontStyle.italic,
                                      fontWeight: FontWeight.w600,
                                      color: metaColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (replyToMessage != null) ...[
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isMine
                                    ? AppColors.black.withValues(alpha: 0.22)
                                    : AppColors.purplePrimary
                                        .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border(
                                  left: BorderSide(
                                    color: isMine
                                        ? AppColors.white.withValues(alpha: 0.85)
                                        : AppColors.purpleBright,
                                    width: 3,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    replyToMessage!.senderId == message.senderId
                                        ? (isMine ? 'You' : peerName)
                                        : (isMine ? peerName : 'You'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isMine
                                          ? AppColors.white
                                          : AppColors.purplePrimary,
                                    ),
                                  ),
                                  Text(
                                    replyToMessage!.listPreviewText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 12, color: metaColor),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          _buildBodyContent(
                            context,
                            textColor: textColor,
                            metaColor: metaColor,
                            isDark: isDark,
                          ),
                          SizedBox(height: isVisualMedia ? 4 : 2),
                          Padding(
                            padding: isVisualMedia
                                ? const EdgeInsets.symmetric(horizontal: 8)
                                : EdgeInsets.zero,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (message.scheduledFor != null) ...[
                                  Icon(Icons.schedule_rounded,
                                      size: 11, color: metaColor),
                                  const SizedBox(width: 4),
                                ],
                                if (message.isSilent) ...[
                                  Icon(Icons.notifications_off_outlined,
                                      size: 11, color: metaColor),
                                  const SizedBox(width: 4),
                                ],
                                if (message.pinned) ...[
                                  Icon(Icons.push_pin_rounded,
                                      size: 11, color: metaColor),
                                  const SizedBox(width: 4),
                                ],
                                if (message.starred) ...[
                                  Icon(Icons.star_rounded,
                                      size: 12, color: metaColor),
                                  const SizedBox(width: 4),
                                ],
                                if (message.editedAt != null &&
                                    !message.deletedForEveryone) ...[
                                  Text(
                                    'Edited · ',
                                    style: TextStyle(
                                        fontSize: 10.5, color: metaColor),
                                  ),
                                ],
                                Text(
                                  timeStr,
                                  style:
                                      TextStyle(fontSize: 10.5, color: metaColor),
                                ),
                                if (isMine && !message.deletedForEveryone) ...[
                                  const SizedBox(width: 4),
                                  MessageStatusTicks(
                                    isPending: message.isPending,
                                    isDelivered: message.isDelivered,
                                    isRead: message.isRead,
                                    onDarkBubble: true,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (reactionEntries.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(
                        left: isMine ? 0 : 18,
                        right: isMine ? 18 : 0,
                        bottom: 4,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkCard : AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.black.withValues(alpha: 0.16),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          reactionEntries.join(' '),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildBodyContent(
    BuildContext context, {
    required Color textColor,
    required Color metaColor,
    required bool isDark,
  }) {
    if (message.deletedForEveryone) {
      return Text(
        'This message was deleted',
        style: TextStyle(
          fontSize: 15 * fontScale,
          fontStyle: FontStyle.italic,
          color: metaColor,
        ),
      );
    }

    if (message.kind == MessageKind.viewOnceConsumed) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.looks_one_outlined, size: 17, color: metaColor),
          const SizedBox(width: 6),
          Text(
            'Opened',
            style: TextStyle(
              fontSize: 14 * fontScale,
              fontStyle: FontStyle.italic,
              color: metaColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }

    if (message.viewOnce &&
        (message.kind == MessageKind.image ||
            message.kind == MessageKind.video)) {
      final isVid = message.kind == MessageKind.video;
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isMine ? null : onOpenMedia,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isMine
                ? AppColors.white.withValues(alpha: 0.14)
                : AppColors.purplePrimary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.looks_one_rounded,
                size: 20,
                color: isMine ? AppColors.white : AppColors.purplePrimary,
              ),
              const SizedBox(width: 8),
              Text(
                isMine
                    ? (isVid ? 'View-once video sent' : 'View-once photo sent')
                    : (isVid ? 'Tap to view video' : 'Tap to view photo'),
                style: TextStyle(
                  fontSize: 14 * fontScale,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (message.kind == MessageKind.voice) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VoiceNotePlayer(message: message, isMine: isMine),
          if (message.transcript != null && message.transcript!.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isMine
                    ? AppColors.white.withValues(alpha: 0.14)
                    : AppColors.purplePrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                message.transcript!,
                style: TextStyle(
                  fontSize: 12.5,
                  color: textColor,
                  fontStyle: FontStyle.italic,
                ),
              ),
            )
          else if (onTranscribeVoice != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onTranscribeVoice,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.subtitles_outlined,
                        size: 14,
                        color: metaColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Transcribe',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: metaColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    }

    if (message.kind == MessageKind.poll) {
      final question = message.metadata['question']?.toString() ?? message.text;
      final options = (message.metadata['options'] is List)
          ? (message.metadata['options'] as List)
              .map((e) => e.toString())
              .toList()
          : const ['Yes', 'No'];
      final votes = message.metadata['votes'] is Map
          ? Map<String, dynamic>.from(message.metadata['votes'] as Map)
          : const <String, dynamic>{};
      final myId = AppScope.of(context).authService.currentUser?.id ?? 'me';
      final myVote = votes[myId];
      final totalVotes = votes.length;

      return SizedBox(
        width: 230,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.poll_rounded, size: 16, color: textColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    question,
                    style: TextStyle(
                      fontSize: 14 * fontScale,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < options.length; i++)
              Builder(
                builder: (_) {
                  final count =
                      votes.values.where((v) => v.toString() == '$i').length;
                  final pct = totalVotes == 0 ? 0.0 : count / totalVotes;
                  final picked = myVote?.toString() == '$i';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onVotePoll?.call(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isMine
                              ? AppColors.white.withValues(
                                  alpha: picked ? 0.24 : 0.12,
                                )
                              : AppColors.purplePrimary.withValues(
                                  alpha: picked ? 0.18 : 0.07,
                                ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  picked
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  size: 16,
                                  color: textColor,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    options[i],
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: picked
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: textColor,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$count',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: metaColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 4,
                                backgroundColor:
                                    textColor.withValues(alpha: 0.15),
                                valueColor: AlwaysStoppedAnimation(
                                  isMine
                                      ? AppColors.white
                                      : AppColors.purpleBright,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            Text(
              '$totalVotes vote${totalVotes == 1 ? '' : 's'} · Tap to vote',
              style: TextStyle(fontSize: 11, color: metaColor),
            ),
          ],
        ),
      );
    }

    if (message.kind == MessageKind.location) {
      final isLive = message.metadata['live'] == true;
      final coords = message.metadata['coords']?.toString() ?? '';
      return SizedBox(
        width: 220,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 92,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isMine
                      ? [
                          AppColors.white.withValues(alpha: 0.18),
                          AppColors.white.withValues(alpha: 0.08),
                        ]
                      : [
                          AppColors.purplePrimary.withValues(alpha: 0.14),
                          AppColors.cyberCyan.withValues(alpha: 0.12),
                        ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isLive ? Icons.share_location_rounded : Icons.location_on_rounded,
                    size: 32,
                    color: isLive ? AppColors.onlineDot : textColor,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isLive ? 'Live Location Active' : 'Pinned Location',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message.text.isEmpty ? 'Shared Location' : message.text,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            if (coords.isNotEmpty)
              Text(coords, style: TextStyle(fontSize: 11.5, color: metaColor)),
          ],
        ),
      );
    }

    if (message.kind == MessageKind.document) {
      final fileName =
          message.metadata['fileName']?.toString() ?? message.text;
      final fileSize = message.metadata['fileSize']?.toString() ?? '';
      final ext = (message.metadata['ext']?.toString() ?? 'PDF').toUpperCase();
      return Container(
        width: 224,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isMine
              ? AppColors.white.withValues(alpha: 0.14)
              : AppColors.purplePrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  ext,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    fileSize.isEmpty ? '$ext Document' : '$fileSize · $ext Document',
                    style: TextStyle(fontSize: 11.5, color: metaColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (message.kind == MessageKind.contact) {
      final name = message.metadata['contactName']?.toString() ?? message.text;
      final handle = message.metadata['contactHandle']?.toString() ?? 'user';
      return Container(
        width: 215,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isMine
              ? AppColors.white.withValues(alpha: 0.14)
              : AppColors.purplePrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.purplePrimary,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    '@$handle',
                    style: TextStyle(fontSize: 12, color: metaColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (message.kind == MessageKind.videoNote) {
      final secs = message.durationSeconds > 0 ? message.durationSeconds : 12;
      return Column(
        children: [
          Container(
            width: 150,
            height: 150,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.heroGradient,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.play_circle_fill_rounded,
                  size: 48,
                  color: AppColors.white,
                ),
                const SizedBox(height: 6),
                Text(
                  '0:${secs.toString().padLeft(2, '0')} · Video Note',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (message.kind == MessageKind.image) {
      return InkWell(
        onTap: onOpenMedia,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              child: SizedBox(
                width: 224,
                height: 170,
                child: _ImageThumb(message: message, isMine: isMine),
              ),
            ),
            if (message.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 0),
                child: Text(
                  message.text,
                  style: TextStyle(
                    fontSize: 14 * fontScale,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (message.kind == MessageKind.video) {
      return InkWell(
        onTap: onOpenMedia,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 224,
              height: 130,
              decoration: const BoxDecoration(
                color: AppColors.black,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_circle_fill_rounded,
                      size: 44, color: AppColors.white),
                  SizedBox(height: 4),
                  Text(
                    'Tap to play video',
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (message.text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 0),
                child: Text(
                  message.text,
                  style: TextStyle(
                    fontSize: 14 * fontScale,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final urlRegex = RegExp(
      r'((https?:\/\/|www\.)[^\s]+)',
      caseSensitive: false,
    );
    final raw = message.text;
    final matches = urlRegex.allMatches(raw).toList();
    if (matches.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            raw,
            style: TextStyle(
              fontSize: 14.5 * fontScale,
              fontWeight: FontWeight.w400,
              height: 1.32,
              color: textColor,
            ),
          ),
          if (translatedText != null &&
              translatedText!.isNotEmpty &&
              translatedText != raw)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: isMine
                    ? AppColors.white.withValues(alpha: 0.14)
                    : AppColors.purplePrimary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                translatedText!,
                style: TextStyle(
                  fontSize: 13 * fontScale,
                  color: textColor,
                  height: 1.32,
                ),
              ),
            ),
        ],
      );
    }

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: raw.substring(cursor, m.start)));
      }
      final urlText = raw.substring(m.start, m.end);
      spans.add(
        TextSpan(
          text: urlText,
          style: TextStyle(
            color: isMine ? AppColors.white : AppColors.purplePrimary,
            decoration: TextDecoration.underline,
            fontWeight: FontWeight.w600,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () {
              AppScope.of(context).notificationService.openExternalUrl(urlText);
            },
        ),
      );
      cursor = m.end;
    }
    if (cursor < raw.length) {
      spans.add(TextSpan(text: raw.substring(cursor)));
    }

    final firstUrl = raw.substring(matches.first.start, matches.first.end);
    final host = Uri.tryParse(
          firstUrl.startsWith('http') ? firstUrl : 'https://$firstUrl',
        )?.host ??
        firstUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: 14.5 * fontScale,
              fontWeight: FontWeight.w400,
              height: 1.32,
              color: textColor,
            ),
            children: spans,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () =>
              AppScope.of(context).notificationService.openExternalUrl(firstUrl),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isMine
                  ? AppColors.white.withValues(alpha: 0.14)
                  : AppColors.purplePrimary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.public_rounded, size: 20, color: textColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        host,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      Text(
                        firstUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: metaColor),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ImageThumb extends StatelessWidget {
  const _ImageThumb({required this.message, required this.isMine});

  final MessageModel message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    if (message.inlineBase64 != null && message.inlineBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(message.inlineBase64!);
        return Image.memory(bytes, fit: BoxFit.cover);
      } catch (_) {}
    }
    if (message.mediaUrl != null && message.mediaUrl!.isNotEmpty) {
      return Image.network(
        message.mediaUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
        color: isMine
            ? AppColors.black.withValues(alpha: 0.35)
            : AppColors.purplePrimary.withValues(alpha: 0.14),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_rounded, size: 40, color: AppColors.white),
            SizedBox(height: 4),
            Text(
              'Tap to open photo',
              style: TextStyle(
                color: AppColors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

class _StickerBubble extends StatelessWidget {
  const _StickerBubble({
    required this.message,
    required this.isMine,
    required this.isDark,
    required this.timeStr,
    required this.metaColor,
  });

  final MessageModel message;
  final bool isMine;
  final bool isDark;
  final String timeStr;
  final Color metaColor;

  @override
  Widget build(BuildContext context) {
    final st = findStickerById(message.stickerId);
    return Container(
      margin: EdgeInsets.only(
        top: 4,
        bottom: 4,
        left: isMine ? 40 : 12,
        right: isMine ? 12 : 40,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isMine
            ? AppColors.purplePrimary
            : (isDark ? AppColors.darkIncomingBubble : AppColors.white),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(st.emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 4),
          Text(
            st.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
              color: isMine
                  ? AppColors.white
                  : (isDark ? AppColors.white : AppColors.purplePrimary),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                timeStr,
                style: TextStyle(
                  fontSize: 10,
                  color: isMine
                      ? AppColors.white.withValues(alpha: 0.78)
                      : metaColor,
                ),
              ),
              if (isMine) ...[
                const SizedBox(width: 4),
                MessageStatusTicks(
                  isPending: message.isPending,
                  isDelivered: message.isDelivered,
                  isRead: message.isRead,
                  onDarkBubble: true,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
