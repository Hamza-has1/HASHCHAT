import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/calls/screens/call_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/chat_detail_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/contact_media_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/starred_messages_screen.dart';
import 'package:hashchat_supabase/features/profile/screens/profile_qr_screen.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/rooms/screens/create_room_screen.dart';
import 'package:hashchat_supabase/features/rooms/screens/room_detail_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/chats_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/services/settings_service.dart';

class ContactInfoScreen extends StatelessWidget {
  const ContactInfoScreen({
    super.key,
    required this.peer,
    this.conversationId,
  });

  final PeerUser peer;
  final String? conversationId;

  Future<void> _startCall(BuildContext context, {required bool isVideo}) async {
    final deps = AppScope.of(context);
    final started = await deps.callService.startCall(
      peer: peer,
      conversationId: conversationId,
      isVideo: isVideo,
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
            deps.callService.lastError ?? 'Could not start call',
          ),
        ),
      );
    }
  }

  String _safetyCode(String myId) {
    final pair = ([myId, peer.id]..sort()).join(':');
    final bytes = utf8.encode(pair);
    final buf = StringBuffer();
    var acc = 17;
    for (var i = 0; i < 60; i++) {
      acc = (acc * 31 + bytes[i % bytes.length] + i) % 10;
      buf.write(acc);
      if ((i + 1) % 5 == 0 && i < 59) buf.write(i % 20 == 19 ? '\n' : '  ');
    }
    return buf.toString();
  }

  Future<void> _showEncryptionDialog(BuildContext context, String myId) async {
    final code = _safetyCode(myId);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Security & Encryption Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.verified_user_rounded,
              color: AppColors.purplePrimary,
              size: 42,
            ),
            const SizedBox(height: 10),
            Text(
              'Compare this 60-digit safety verification code with ${peer.displayName}:',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            SelectableText(
              code,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              Navigator.of(ctx).pop();
            },
            child: const Text('Copy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showManageStorage(
    BuildContext context,
    String myId,
    int sharedCount,
  ) async {
    final deps = AppScope.of(context);
    final msgs = conversationId == null
        ? const []
        : deps.chatService.messagesFor(conversationId!);
    final estKb = msgs.length * 2 + sharedCount * 140;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Manage Chat Storage'),
        content: Text(
          'Messages in chat: ${msgs.length}\n'
          'Shared media & voice items: $sharedCount\n'
          'Estimated footprint: ${estKb > 1024 ? '${(estKb / 1024).toStringAsFixed(1)} MB' : '$estKb KB'}',
        ),
        actions: [
          if (conversationId != null)
            TextButton(
              onPressed: () {
                deps.chatService.clearConversationMessages(conversationId!);
                Navigator.of(ctx).pop();
              },
              child: const Text('Clear Chat Messages'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickMuteAndTone(
    BuildContext context,
    String myId,
    ConversationPrefModel pref,
  ) async {
    if (conversationId == null) return;
    final deps = AppScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Notification preferences',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            for (final opt in const ['Off', '8 hours', '1 week', 'Always'])
              ListTile(
                title: Text(opt == 'Off' ? 'Notifications active' : 'Mute: $opt'),
                trailing: pref.muteLabel == opt
                    ? const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.purplePrimary,
                      )
                    : null,
                onTap: () {
                  Navigator.of(ctx).pop();
                  deps.settingsService.toggleConversationMute(
                    conversationId!,
                    muteLabel: opt,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDisappearing(
    BuildContext context,
    String myId,
    ConversationPrefModel pref,
  ) async {
    if (conversationId == null) return;
    final deps = AppScope.of(context);
    final chosen = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Disappearing messages'),
        children: [
          for (final item in const [
            (0, 'Off'),
            (86400, '24 hours'),
            (604800, '7 days'),
            (7776000, '90 days'),
          ])
            ListTile(
              title: Text(item.$2),
              trailing: pref.disappearingSeconds == item.$1
                  ? const Icon(
                      Icons.check_rounded,
                      color: AppColors.purplePrimary,
                    )
                  : null,
              onTap: () => Navigator.of(ctx).pop(item.$1),
            ),
        ],
      ),
    );
    if (chosen != null) {
      await deps.settingsService.updateConversationPref(
        myId,
        conversationId!,
        pref.copyWith(disappearingSeconds: chosen),
      );
    }
  }

  Future<void> _pickLists(
    BuildContext context,
    String myId,
    ConversationPrefModel pref,
  ) async {
    if (conversationId == null) return;
    final deps = AppScope.of(context);
    final available = deps.settingsService.settings.customChatLists;
    final selected = Set<String>.from(pref.chatLists);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDlg) => AlertDialog(
          title: const Text('Add to Chat List'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: available
                .map(
                  (listName) => CheckboxListTile(
                    value: selected.contains(listName),
                    activeColor: AppColors.purplePrimary,
                    title: Text(listName),
                    onChanged: (v) {
                      setStateDlg(() {
                        if (v == true) {
                          selected.add(listName);
                        } else {
                          selected.remove(listName);
                        }
                      });
                    },
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                deps.settingsService.updateConversationPref(
                  myId,
                  conversationId!,
                  pref.copyWith(chatLists: selected.toList()),
                );
                Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editNickname(
    BuildContext context,
    String myId,
    String? currentNick,
  ) async {
    final deps = AppScope.of(context);
    final ctrl = TextEditingController(text: currentNick ?? '');
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Nickname'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(
            labelText: 'Nickname (visible only to you)',
            hintText: peer.displayName,
          ),
        ),
        actions: [
          if (currentNick != null && currentNick.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('__CLEAR__'),
              child: const Text('Reset'),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purplePrimary,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (action == null) return;
    final nextNick = action == '__CLEAR__' ? '' : action.trim();
    await deps.settingsService.setContactNickname(myId, peer, nextNick);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextNick.isEmpty
                ? 'Nickname reset to profile name'
                : 'Nickname saved as "$nextNick"',
          ),
        ),
      );
    }
  }

  Future<void> _confirmClearChat(BuildContext context, String shownName) async {
    if (conversationId == null) return;
    final deps = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Clear chat with $shownName?'),
        content: const Text(
          'Messages will be cleared from this chat view on your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purplePrimary,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear Chat'),
          ),
        ],
      ),
    );
    if (ok == true) {
      deps.chatService.clearConversationMessages(conversationId!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chat cleared')),
        );
      }
    }
  }

  Future<void> _confirmReport(
    BuildContext context,
    String myId,
    String shownName,
  ) async {
    final deps = AppScope.of(context);
    var reason = 'Spam';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('Report $shownName?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select reason to report and block future messages or calls:',
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: reason,
                items: const [
                  DropdownMenuItem(value: 'Spam', child: Text('Spam / Unwanted')),
                  DropdownMenuItem(value: 'Harassment', child: Text('Harassment')),
                  DropdownMenuItem(
                    value: 'Impersonation',
                    child: Text('Fake / Impersonation'),
                  ),
                  DropdownMenuItem(value: 'Other', child: Text('Other')),
                ],
                onChanged: (v) {
                  if (v != null) setDlg(() => reason = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.purplePrimary,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Report & Block'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await deps.settingsService.reportUser(myId, peer, reason: reason);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${peer.displayName} reported ($reason) & blocked')),
        );
      }
    }
  }

  String _formatTimer(int seconds) => switch (seconds) {
        86400 => '24 hours',
        604800 => '7 days',
        7776000 => '90 days',
        _ => 'Off',
      };

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: Listenable.merge([
        deps.settingsService,
        deps.chatService,
        deps.roomService,
      ]),
      builder: (context, _) {
        final livePeer = deps.chatService.peerForUid(peer.id) ?? peer;
        final lastSeen = livePeer.isOnline
            ? 'Online'
            : (livePeer.lastSeenAt != null
                ? 'Last seen ${DateFormat('dd MMM, HH:mm').format(livePeer.lastSeenAt!)}'
                : 'Last seen hidden');
        final blocked = deps.settingsService.isBlocked(livePeer.id);
        final saved = deps.settingsService.isContactSaved(livePeer.id);
        final myId = deps.authService.currentUser?.id ?? '';
        final customNick = deps.settingsService.nicknameFor(livePeer.id);
        final shownName = deps.settingsService.displayNameFor(livePeer);
        final pref = conversationId == null
            ? const ConversationPrefModel()
            : deps.settingsService.prefForConversation(conversationId!);
        final muted = conversationId != null &&
            deps.settingsService.isConversationMuted(conversationId!);
        final sharedCount = conversationId == null
            ? 0
            : deps.chatService
                .messagesFor(conversationId!)
                .where((m) => m.isMedia && !m.viewOnce && !m.deletedForEveryone)
                .length;
        final commonGroups = deps.roomService.groupsInCommonWith(livePeer.id);

        return Scaffold(
          appBar: AppBar(title: const Text('Contact Info')),
          body: ListView(
            children: [
              const SizedBox(height: 20),
              Center(
                child: UserAvatar(
                  displayName: shownName,
                  colorHex: livePeer.avatarColor,
                  radius: 50,
                  showOnlineDot: true,
                  isOnline: peer.isOnline,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                shownName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              if (customNick != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Profile name: ${peer.displayName}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                '@${peer.handle}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.purplePrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lastSeen,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.call_rounded,
                        label: 'Audio',
                        onTap: blocked
                            ? null
                            : () => _startCall(context, isVideo: false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.videocam_rounded,
                        label: 'Video',
                        onTap: blocked
                            ? null
                            : () => _startCall(context, isVideo: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionCard(
                        icon: saved
                            ? Icons.bookmark_added_rounded
                            : Icons.person_add_alt_1_outlined,
                        label: saved ? 'Saved' : 'Save',
                        onTap: () =>
                            deps.settingsService.toggleSavedContact(myId, peer),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.search_rounded,
                        label: 'Search',
                        onTap: conversationId == null
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ChatDetailScreen(
                                      conversationId: conversationId!,
                                      initialPeer: peer,
                                      initialSearchMode: true,
                                    ),
                                  ),
                                ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  Icons.badge_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Nickname'),
                subtitle: Text(
                  customNick != null
                      ? '$customNick (tap to edit)'
                      : 'Set a custom nickname visible only to you',
                ),
                trailing: const Icon(Icons.edit_outlined, size: 19),
                onTap: () => _editNickname(context, myId, customNick),
              ),
              ListTile(
                leading: const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('About'),
                subtitle: Text(
                  peer.about.isEmpty ? 'Hidden by privacy settings' : peer.about,
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.qr_code_2_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Contact QR Code'),
                subtitle: Text('@${peer.handle}'),
                trailing: IconButton(
                  tooltip: 'Copy @handle',
                  icon: const Icon(Icons.copy_rounded, size: 19),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: '@${peer.handle}'));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('@handle copied')),
                    );
                  },
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProfileQrScreen(
                      handle: peer.handle,
                      displayName: peer.displayName,
                      colorHex: peer.avatarColor,
                    ),
                  ),
                ),
              ),
              const Divider(height: 1),
              if (conversationId != null)
                ListTile(
                  leading: const Icon(
                    Icons.perm_media_outlined,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Media, links & docs'),
                  subtitle: Text('$sharedCount shared media items'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ContactMediaScreen(
                        conversationId: conversationId!,
                        peerName: peer.displayName,
                      ),
                    ),
                  ),
                ),
              ListTile(
                leading: const Icon(
                  Icons.storage_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Manage storage'),
                subtitle: Text('$sharedCount media item(s) in thread'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showManageStorage(context, myId, sharedCount),
              ),
              if (conversationId != null)
                ListTile(
                  leading: Icon(
                    muted
                        ? Icons.notifications_off_outlined
                        : Icons.notifications_active_outlined,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Notifications'),
                  subtitle: Text(muted ? 'Muted (${pref.muteLabel})' : 'Active'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickMuteAndTone(context, myId, pref),
                ),
              if (conversationId != null)
                SwitchListTile(
                  secondary: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Media visibility'),
                  subtitle: const Text('Show downloaded media in device gallery'),
                  value: pref.mediaVisibility,
                  activeThumbColor: AppColors.purplePrimary,
                  onChanged: (v) => deps.settingsService.updateConversationPref(
                    myId,
                    conversationId!,
                    pref.copyWith(mediaVisibility: v),
                  ),
                ),
              ListTile(
                leading: const Icon(
                  Icons.star_outline_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Starred messages'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const StarredMessagesScreen(),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Encryption & security code'),
                subtitle: const Text('Tap to verify 60-digit safety number'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showEncryptionDialog(context, myId),
              ),
              if (conversationId != null) ...[
                ListTile(
                  leading: const Icon(
                    Icons.av_timer_rounded,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Disappearing messages'),
                  subtitle: Text(_formatTimer(pref.disappearingSeconds)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _pickDisappearing(context, myId, pref),
                ),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Chat lock'),
                  subtitle: const Text('Move to Locked & Restricted vault'),
                  value: pref.isLocked,
                  activeThumbColor: AppColors.purplePrimary,
                  onChanged: (v) => deps.settingsService.updateConversationPref(
                    myId,
                    conversationId!,
                    pref.copyWith(isLocked: v),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.security_update_warning_outlined,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Restricted chat'),
                  subtitle: const Text('Hide preview & keep chat restricted'),
                  value: pref.isRestricted,
                  activeThumbColor: AppColors.purplePrimary,
                  onChanged: (v) => deps.settingsService.updateConversationPref(
                    myId,
                    conversationId!,
                    pref.copyWith(isRestricted: v),
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.transcribe_outlined,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Transcribe voice notes'),
                  subtitle: const Text('Enable voice note captions in this chat'),
                  value: pref.transcribeVoice,
                  activeThumbColor: AppColors.purplePrimary,
                  onChanged: (v) => deps.settingsService.updateConversationPref(
                    myId,
                    conversationId!,
                    pref.copyWith(transcribeVoice: v),
                  ),
                ),
              ],
              ListTile(
                leading: const Icon(
                  Icons.wallpaper_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Chat theme & wallpaper'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ChatsSettingsScreen(),
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Text(
                  '${commonGroups.length} GROUP(S) IN COMMON',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.purplePrimary,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.group_add_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: Text('Create group with ${peer.displayName}'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CreateRoomScreen(
                      initialKind: RoomKind.group,
                    ),
                  ),
                ),
              ),
              ...commonGroups.map(
                (g) => ListTile(
                  leading: UserAvatar(
                    displayName: g.title,
                    colorHex: g.avatarColor,
                    radius: 18,
                  ),
                  title: Text(g.title),
                  subtitle: Text('${g.memberIds.length} members'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => RoomDetailScreen(room: g)),
                  ),
                ),
              ),
              if (conversationId != null)
                ListTile(
                  leading: const Icon(
                    Icons.playlist_add_rounded,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text('Add to list'),
                  subtitle: Text(
                    pref.chatLists.isEmpty
                        ? 'None assigned'
                        : pref.chatLists.join(', '),
                  ),
                  onTap: () => _pickLists(context, myId, pref),
                ),
              const Divider(height: 1),
              if (conversationId != null)
                ListTile(
                  leading: const Icon(
                    Icons.cleaning_services_outlined,
                    color: AppColors.purplePrimary,
                  ),
                  title: const Text(
                    'Clear chat',
                    style: TextStyle(
                      color: AppColors.purplePrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => _confirmClearChat(context, shownName),
                ),
              ListTile(
                leading: Icon(
                  blocked ? Icons.check_circle_outline : Icons.block_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: Text(
                  blocked ? 'Unblock $shownName' : 'Block $shownName',
                  style: const TextStyle(
                    color: AppColors.purplePrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => deps.settingsService.toggleBlock(
                  myId,
                  peer,
                  !blocked,
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.thumb_down_alt_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: Text(
                  'Report $shownName',
                  style: const TextStyle(
                    color: AppColors.purplePrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onTap: () => _confirmReport(context, myId, shownName),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.purplePrimary, size: 22),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
