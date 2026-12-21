import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/theme/app_theme.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/features/calls/screens/calls_history_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/chats_list_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/search_users_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/starred_messages_screen.dart';
import 'package:hashchat_supabase/features/profile/screens/profile_screen.dart';
import 'package:hashchat_supabase/features/profile/screens/qr_scanner_screen.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/rooms/screens/communities_tab_screen.dart';
import 'package:hashchat_supabase/features/rooms/screens/create_room_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/event_broadcast_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/linked_devices_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/settings_main_screen.dart';
import 'package:hashchat_supabase/features/status/screens/status_composer_screen.dart';
import 'package:hashchat_supabase/features/status/screens/updates_tab_screen.dart';

enum _HomeMenuAction {
  newGroup,
  newCommunity,
  eventBroadcast,
  linkedDevices,
  starred,
  readAll,
  scanQr,
  profile,
  settings,
  logout,
}

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _tabIndex = 0;
  String _promptedVersion = '1.0.0';

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SearchUsersScreen()),
    );
  }

  Future<void> _showNewChatMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LuxurySectionLabel(
                'Create New Conversation',
                padding: EdgeInsets.fromLTRB(6, 0, 6, 10),
              ),
              LuxuryCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: const LuxuryIconBadge(
                        icon: Icons.person_add_alt_1_rounded,
                        gold: true,
                      ),
                      title: const Text('Add New Contact'),
                      subtitle: const Text('Find a person by @handle'),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openSearch();
                      },
                    ),
                    ListTile(
                      leading: const LuxuryIconBadge(
                        icon: Icons.group_add_rounded,
                      ),
                      title: const Text('New Group'),
                      subtitle: const Text('Create a multi-member group chat'),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateRoomScreen(
                              initialKind: RoomKind.group,
                            ),
                          ),
                        );
                      },
                    ),
                    ListTile(
                      leading: const LuxuryIconBadge(
                        icon: Icons.groups_rounded,
                      ),
                      title: const Text('New Community'),
                      subtitle: const Text('Start a topic community'),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateRoomScreen(
                              initialKind: RoomKind.community,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleDayNight() async {
    final deps = AppScope.of(context);
    if (!deps.settingsService.settings.allowDarkMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Night Mode is currently disabled by Admin'),
        ),
      );
      return;
    }
    final nextMode =
        deps.themeController.toggleDayNight(Theme.of(context).brightness);
    final myId = deps.authService.currentUser?.id ?? '';
    await deps.settingsService.updateSettings(
      myId,
      deps.settingsService.settings.copyWith(themeMode: nextMode),
    );
  }

  Future<void> _handleMenu(_HomeMenuAction action) async {
    final deps = AppScope.of(context);
    switch (action) {
      case _HomeMenuAction.newGroup:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const CreateRoomScreen(initialKind: RoomKind.group),
          ),
        );
      case _HomeMenuAction.newCommunity:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                const CreateRoomScreen(initialKind: RoomKind.community),
          ),
        );
      case _HomeMenuAction.eventBroadcast:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const EventBroadcastScreen()),
        );
      case _HomeMenuAction.linkedDevices:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LinkedDevicesScreen()),
        );
      case _HomeMenuAction.starred:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StarredMessagesScreen()),
        );
      case _HomeMenuAction.readAll:
        await deps.chatService.markAllConversationsRead();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('All chats marked as read')),
          );
        }
      case _HomeMenuAction.scanQr:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const QrScannerScreen()),
        );
      case _HomeMenuAction.profile:
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProfileScreen()),
        );
      case _HomeMenuAction.settings:
        setState(() => _tabIndex = 4);
      case _HomeMenuAction.logout:
        await deps.notificationService.clearBackgroundConfig();
        await deps.notificationService.stopNativeKeepAlive();
        await deps.chatService.clearMemory();
        deps.settingsService.clearMemory();
        deps.statusService.clearMemory();
        deps.roomService.clearMemory();
        await deps.authService.logout();
    }
  }

  void _maybeShowUpdateDialog(String version, String notes, String apkUrl) {
    if (version == '1.0.0' || version == _promptedVersion) return;
    _promptedVersion = version;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final deps = AppScope.of(context);
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('App Update Available (v$version)'),
          content: Text(
            notes.isNotEmpty
                ? notes
                : 'A new version of HashChat is available on GitHub. Update now for the latest fixes and features.',
            style: const TextStyle(fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.purplePrimary,
                foregroundColor: AppColors.white,
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                final targetUrl = apkUrl.isNotEmpty
                    ? apkUrl
                    : 'https://github.com/';
                await deps.notificationService.openExternalUrl(targetUrl);
              },
              child: const Text('Update'),
            ),
          ],
        ),
      );
    });
  }

  String _titleForTab(int idx) => switch (idx) {
        1 => 'Updates',
        2 => 'Communities',
        3 => 'Calls',
        4 => 'Settings',
        _ => 'HashChat',
      };

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: Listenable.merge([
        deps.chatService,
        deps.authService,
        deps.themeController,
        deps.settingsService,
      ]),
      builder: (context, _) {
        final s = deps.settingsService.settings;
        if (s.latestAppVersion != '1.0.0' &&
            s.latestAppVersion != _promptedVersion) {
          _maybeShowUpdateDialog(
            s.latestAppVersion,
            s.latestUpdateNotes,
            s.latestApkUrl,
          );
        }

        final totalUnread = deps.chatService.conversations.fold<int>(
          0,
          (sum, c) => sum + c.unreadCount,
        );

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                if (_tabIndex == 0) ...[
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: AppColors.heroGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.purpleBright.withValues(alpha: 0.32),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.tag_rounded,
                      size: 16,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Text(
                  _titleForTab(_tabIndex),
                  style: TextStyle(
                    fontFamily: AppTheme.displayFont,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.45,
                  ),
                ),
                if (_tabIndex == 0 && totalUnread > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      gradient: AppColors.heroGradient,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$totalUnread',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              IconButton(
                tooltip: isDark ? 'Day Mode' : 'Night Mode',
                onPressed: _toggleDayNight,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  transitionBuilder: (child, anim) => RotationTransition(
                    turns: Tween(begin: 0.75, end: 1.0).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    key: ValueKey(isDark),
                    color: isDark
                        ? AppColors.white
                        : AppColors.purplePrimary,
                    size: 21,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Find users by @handle',
                onPressed: _openSearch,
                icon: const Icon(Icons.search_rounded, size: 22),
              ),
              PopupMenuButton<_HomeMenuAction>(
                tooltip: 'Menu',
                onSelected: _handleMenu,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _HomeMenuAction.newGroup,
                    child: Text('New group'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.newCommunity,
                    child: Text('New community'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.eventBroadcast,
                    child: Text('Event broadcast'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.linkedDevices,
                    child: Text('Linked devices'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.starred,
                    child: Text('Starred messages'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.readAll,
                    child: Text('Read all'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.scanQr,
                    child: Text('Scan QR'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.profile,
                    child: Text('Profile'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.settings,
                    child: Text('Settings'),
                  ),
                  PopupMenuItem(
                    value: _HomeMenuAction.logout,
                    child: Text('Log out'),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              if (s.adminAnnouncement.trim().isNotEmpty)
                _ScrollingAnnouncementBanner(
                  message: s.adminAnnouncement.trim(),
                  hasUpdate: s.latestApkUrl.trim().isNotEmpty &&
                      s.latestAppVersion != '1.0.0',
                  onTap: () {
                    if (s.latestApkUrl.trim().isNotEmpty) {
                      _promptedVersion = '';
                      _maybeShowUpdateDialog(
                        s.latestAppVersion,
                        s.latestUpdateNotes.isNotEmpty
                            ? s.latestUpdateNotes
                            : s.adminAnnouncement,
                        s.latestApkUrl,
                      );
                    }
                  },
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutExpo,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.015),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: switch (_tabIndex) {
                        1 => const UpdatesTabScreen(key: ValueKey('updates_tab')),
                        2 => const CommunitiesTabScreen(
                            key: ValueKey('communities_tab'),
                          ),
                        3 => const CallsHistoryScreen(key: ValueKey('calls_tab')),
                        4 => const SettingsMainScreen(
                            key: ValueKey('settings_tab'),
                            embedded: true,
                          ),
                        _ => const ChatsListScreen(key: ValueKey('chats_tab')),
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1.0,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: GlassSurface(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  borderRadius: 26,
                  gilded: true,
                  child: NavigationBar(
                height: 64,
                backgroundColor: Colors.transparent,
                selectedIndex: _tabIndex,
                onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                destinations: [
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: totalUnread > 0,
                      backgroundColor: AppColors.purpleBright,
                      textColor: AppColors.white,
                      label: Text('$totalUnread'),
                      child: const Icon(Icons.chat_bubble_outline_rounded),
                    ),
                    selectedIcon: const Icon(Icons.chat_bubble_rounded),
                    label: 'Chats',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.donut_large_outlined),
                    selectedIcon: Icon(Icons.donut_large_rounded),
                    label: 'Updates',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.groups_outlined),
                    selectedIcon: Icon(Icons.groups_rounded),
                    label: 'Communities',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.call_outlined),
                    selectedIcon: Icon(Icons.call_rounded),
                    label: 'Calls',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings_rounded),
                    label: 'Settings',
                  ),
                ],
              ),
            ),
          ),
          ),
          ),
          floatingActionButton: _tabIndex == 4
              ? null
              : Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.purpleBright.withValues(alpha: 0.42),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: FloatingActionButton(
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    tooltip: switch (_tabIndex) {
                      1 => 'Add Status',
                      2 => 'New Community / Group',
                      3 => 'Start call',
                      _ => 'New chat options',
                    },
                    onPressed: () {
                      if (_tabIndex == 1) {
                        if (!s.allowStatuses) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Status service unavailable by Admin'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StatusComposerScreen(),
                          ),
                        );
                      } else if (_tabIndex == 2) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateRoomScreen(
                              initialKind: RoomKind.community,
                            ),
                          ),
                        );
                      } else if (_tabIndex == 3) {
                        _openSearch();
                      } else {
                        _showNewChatMenu();
                      }
                    },
                    child: Icon(
                      switch (_tabIndex) {
                        1 => Icons.camera_alt_rounded,
                        2 => Icons.group_add_rounded,
                        3 => Icons.add_ic_call_rounded,
                        _ => Icons.chat_rounded,
                      },
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _ScrollingAnnouncementBanner extends StatefulWidget {
  const _ScrollingAnnouncementBanner({
    required this.message,
    required this.hasUpdate,
    required this.onTap,
  });

  final String message;
  final bool hasUpdate;
  final VoidCallback onTap;

  @override
  State<_ScrollingAnnouncementBanner> createState() =>
      _ScrollingAnnouncementBannerState();
}

class _ScrollingAnnouncementBannerState
    extends State<_ScrollingAnnouncementBanner> {
  final ScrollController _scroll = ScrollController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 35), (_) {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      if (max <= 0) return;
      final next = _scroll.offset + 1.2;
      if (next >= max) {
        _scroll.jumpTo(0);
      } else {
        _scroll.jumpTo(next);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repeated =
        '${widget.message}     •     ${widget.message}     •     ${widget.message}';
    return InkWell(
      onTap: widget.onTap,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          children: [
            const Icon(
              Icons.campaign_rounded,
              size: 16,
              color: AppColors.white,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: Text(
                  repeated,
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            if (widget.hasUpdate)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Text(
                  'UPDATE',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
