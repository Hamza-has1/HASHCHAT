import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/chat/models/conversation_model.dart';
import 'package:hashchat_supabase/features/chat/screens/chat_detail_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/search_users_screen.dart';
import 'package:hashchat_supabase/features/chat/widgets/chat_list_tile.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/rooms/screens/create_room_screen.dart';
import 'package:hashchat_supabase/features/rooms/screens/room_detail_screen.dart';

class ChatsListScreen extends StatefulWidget {
  const ChatsListScreen({super.key});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> {
  final _filterCtrl = TextEditingController();
  String _query = '';
  String _selectedChip = 'All';

  bool _showFiltersAndArchive = true;
  bool _viewingArchived = false;
  bool _viewingLocked = false;

  @override
  void dispose() {
    _filterCtrl.dispose();
    super.dispose();
  }

  bool _onScrollNotification(UserScrollNotification notification) {
    if (notification.direction == ScrollDirection.reverse &&
        _showFiltersAndArchive) {
      setState(() => _showFiltersAndArchive = false);
    } else if (notification.direction == ScrollDirection.forward &&
        !_showFiltersAndArchive) {
      setState(() => _showFiltersAndArchive = true);
    }
    return false;
  }

  Future<void> _showConversationOptions(ConversationModel conv) async {
    final deps = AppScope.of(context);
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                conv.isArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
              title: Text(conv.isArchived ? 'Unarchive chat' : 'Archive chat'),
              onTap: () {
                Navigator.of(ctx).pop();
                deps.chatService.toggleArchive(conv.id);
              },
            ),
            ListTile(
              leading: Icon(
                conv.isFavorite ? Icons.star_border_rounded : Icons.star_rounded,
              ),
              title: Text(
                conv.isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                deps.chatService.toggleFavorite(conv.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final meId = deps.authService.currentUser?.id ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: Listenable.merge([
        deps.chatService,
        deps.settingsService,
        deps.roomService,
      ]),
      builder: (context, _) {
        final all = deps.chatService.conversations;
        final archivedCount = all.where((c) => c.isArchived).length;
        final lockedCount = all
            .where((c) => deps.settingsService.isConversationHiddenInMainList(c.id))
            .length;
        final groups = deps.roomService.groups;
        final customLists = deps.settingsService.settings.customChatLists;

        final chips = <String>[
          'All',
          'Unread',
          'Favorites',
          'Groups',
          ...customLists,
        ];

        final filtered = all.where((c) {
          final isHiddenLock =
              deps.settingsService.isConversationHiddenInMainList(c.id);
          if (_viewingLocked) {
            if (!isHiddenLock) return false;
          } else if (_viewingArchived) {
            if (!c.isArchived || isHiddenLock) return false;
          } else {
            if (c.isArchived || isHiddenLock) return false;
          }
          if (_selectedChip == 'Unread' && c.unreadCount == 0) return false;
          if (_selectedChip == 'Favorites' && !c.isFavorite) return false;
          if (_selectedChip == 'Groups') return false;
          if (customLists.contains(_selectedChip) &&
              !deps.settingsService.matchesCustomList(c.id, _selectedChip)) {
            return false;
          }
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          final shownName =
              deps.settingsService.displayNameFor(c.peer).toLowerCase();
          return shownName.contains(q) ||
              c.peer.displayName.toLowerCase().contains(q) ||
              c.peer.handle.toLowerCase().contains(q) ||
              (c.lastMessage?.text.toLowerCase().contains(q) ?? false);
        }).toList();

        return Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: _showFiltersAndArchive ? null : 0,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(),
              child: _showFiltersAndArchive
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                          child: SizedBox(
                            height: 40,
                            child: TextField(
                              controller: _filterCtrl,
                              style: const TextStyle(fontSize: 13.5),
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                hintText: 'Search chats...',
                                hintStyle: const TextStyle(fontSize: 13),
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  size: 19,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.purplePrimary,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: isDark
                                    ? AppColors.darkCard
                                    : AppColors.lightSurface,
                                suffixIcon: _query.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                        ),
                                        onPressed: () {
                                          _filterCtrl.clear();
                                          setState(() => _query = '');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 34,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            children: [
                              for (final chip in chips)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: ChoiceChip(
                                    label: Text(
                                      chip,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: (!_viewingArchived &&
                                                !_viewingLocked &&
                                                _selectedChip == chip)
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: (!_viewingArchived &&
                                                !_viewingLocked &&
                                                _selectedChip == chip)
                                            ? AppColors.white
                                            : (isDark
                                                ? AppColors.darkTextPrimary
                                                : AppColors.lightTextPrimary),
                                      ),
                                    ),
                                    visualDensity: const VisualDensity(
                                      horizontal: -2,
                                      vertical: -4,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    selected: !_viewingArchived &&
                                        !_viewingLocked &&
                                        _selectedChip == chip,
                                    selectedColor: AppColors.purplePrimary,
                                    backgroundColor: isDark
                                        ? AppColors.darkCard
                                        : AppColors.lightSurface,
                                    side: BorderSide.none,
                                    showCheckmark: false,
                                    onSelected: (_) {
                                      setState(() {
                                        _viewingArchived = false;
                                        _viewingLocked = false;
                                        _selectedChip = chip;
                                      });
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!_viewingArchived &&
                            !_viewingLocked &&
                            _selectedChip == 'All' &&
                            _query.isEmpty) ...[
                          Builder(
                            builder: (_) {
                              final onlineConvs = all
                                  .where(
                                    (c) => !c.isArchived && c.peer.isOnline,
                                  )
                                  .toList();
                              if (onlineConvs.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return SizedBox(
                                height: 78,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    8,
                                    14,
                                    2,
                                  ),
                                  itemCount: onlineConvs.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 14),
                                  itemBuilder: (_, idx) {
                                    final c = onlineConvs[idx];
                                    final firstName = c.peer.displayName
                                        .trim()
                                        .split(' ')
                                        .first;
                                    return InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ChatDetailScreen(
                                            conversationId: c.id,
                                            initialPeer: c.peer,
                                          ),
                                        ),
                                      ),
                                      child: SizedBox(
                                        width: 58,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            UserAvatar(
                                              displayName: c.peer.displayName,
                                              colorHex: c.peer.avatarColor,
                                              radius: 22,
                                              showOnlineDot: true,
                                              isOnline: true,
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              firstName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? AppColors.darkTextPrimary
                                                    : AppColors.lightTextPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ],
                        if (!_viewingArchived && !_viewingLocked) ...[
                          if (lockedCount > 0)
                            ListTile(
                              dense: true,
                              visualDensity: const VisualDensity(vertical: -3),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              onTap: () =>
                                  setState(() => _viewingLocked = true),
                              leading: Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: isDark
                                    ? AppColors.white
                                    : AppColors.purplePrimary,
                              ),
                              title: const Text(
                                'Locked Chats',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: Text(
                                '$lockedCount',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.white
                                      : AppColors.purplePrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (archivedCount > 0)
                            ListTile(
                              dense: true,
                              visualDensity: const VisualDensity(vertical: -3),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              onTap: () =>
                                  setState(() => _viewingArchived = true),
                              leading: Icon(
                                Icons.archive_outlined,
                                size: 18,
                                color: isDark
                                    ? AppColors.white
                                    : AppColors.purplePrimary,
                              ),
                              title: const Text(
                                'Archived',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: Text(
                                '$archivedCount',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.white
                                      : AppColors.purplePrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ] else
                          ListTile(
                            dense: true,
                            visualDensity: const VisualDensity(vertical: -3),
                            onTap: () => setState(() {
                              _viewingArchived = false;
                              _viewingLocked = false;
                            }),
                            leading: Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                              color: isDark
                                  ? AppColors.white
                                  : AppColors.purplePrimary,
                            ),
                            title: const Text(
                              'Back to all chats',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: NotificationListener<UserScrollNotification>(
                onNotification: _onScrollNotification,
                child: _selectedChip == 'Groups' &&
                        !_viewingArchived &&
                        !_viewingLocked
                    ? (groups.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.groups_outlined,
                                    size: 56,
                                    color: AppColors.purplePrimary,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No Groups yet',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.purplePrimary,
                                      foregroundColor: AppColors.white,
                                    ),
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const CreateRoomScreen(
                                          initialKind: RoomKind.group,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.group_add_rounded),
                                    label: const Text('New Group'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: groups.length,
                            itemBuilder: (_, idx) {
                              final g = groups[idx];
                              return ListTile(
                                leading: UserAvatar(
                                  displayName: g.title,
                                  colorHex: g.avatarColor,
                                  radius: 22,
                                ),
                                title: Text(
                                  g.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${g.memberIds.length} participants',
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => RoomDetailScreen(room: g),
                                  ),
                                ),
                              );
                            },
                          ))
                    : (filtered.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(32, 68, 32, 32),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 56,
                                      color: isDark
                                          ? AppColors.purpleSoft
                                          : AppColors.purplePrimary,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      _viewingLocked
                                          ? 'No locked or restricted chats'
                                          : (_viewingArchived
                                              ? 'No archived chats'
                                              : 'No chats yet'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Tap the search button or New Chat button to find anyone worldwide by @handle.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    FilledButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const SearchUsersScreen(),
                                          ),
                                        );
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.purplePrimary,
                                        foregroundColor: AppColors.white,
                                      ),
                                      icon: const Icon(Icons.search_rounded),
                                      label: const Text('Find @handle'),
                                    ),
                                    const SizedBox(height: 10),
                                    OutlinedButton.icon(
                                      onPressed: () {
                                        final myHandle =
                                            deps.authService.currentUser?.handle ??
                                                '';
                                        final invite =
                                            'Join me on HashChat: https://hashchat-app-live.web.app (search @$myHandle)';
                                        Clipboard.setData(
                                          ClipboardData(text: invite),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Invite link & @handle copied',
                                            ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.share_rounded),
                                      label: const Text('Share My Invite Link'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            itemBuilder: (_, idx) {
                              final conv = filtered[idx];
                              return ChatListTile(
                                conversation: conv,
                                myUserId: meId,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ChatDetailScreen(
                                        conversationId: conv.id,
                                        initialPeer: conv.peer,
                                      ),
                                    ),
                                  );
                                },
                                onLongPress: () => _showConversationOptions(conv),
                              );
                            },
                          )),
              ),
            ),
          ],
        );
      },
    );
  }
}
