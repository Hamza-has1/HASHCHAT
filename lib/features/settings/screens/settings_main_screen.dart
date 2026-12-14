import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/chat/screens/starred_messages_screen.dart';
import 'package:hashchat_supabase/features/profile/screens/profile_qr_screen.dart';
import 'package:hashchat_supabase/features/profile/screens/profile_screen.dart';
import 'package:hashchat_supabase/features/profile/screens/qr_scanner_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/accessibility_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/account_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/agents_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/app_info_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/app_updates_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/chat_list_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/chats_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/event_broadcast_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/help_feedback_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/invite_friend_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/languages_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/linked_devices_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/notifications_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/parental_controls_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/privacy_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/storage_settings_screen.dart';
import 'package:hashchat_supabase/features/settings/screens/subscriptions_settings_screen.dart';

class SettingsMainScreen extends StatelessWidget {
  const SettingsMainScreen({super.key, this.embedded = false});

  final bool embedded;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);

    return AnimatedBuilder(
      animation: Listenable.merge([
        deps.authService,
        deps.settingsService,
      ]),
      builder: (context, _) {
        final user = deps.authService.currentUser;
        final s = deps.settingsService.settings;

        final listBody = ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          children: [
            if (user != null)
              LuxuryCard(
                gilded: true,
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  onTap: () => _push(context, const ProfileScreen()),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  leading: UserAvatar(
                    displayName: user.displayName,
                    colorHex: user.avatarColor,
                    radius: 28,
                    isOnline: true,
                    gildedRing: true,
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          user.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const LuxuryGoldBadge(label: 'ATELIER'),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text('@${user.handle} · ${user.about}'),
                  ),
                  trailing: IconButton(
                    tooltip: 'My QR Code',
                    icon: const LuxuryIconBadge(
                      icon: Icons.qr_code_2_rounded,
                      gold: true,
                      size: 38,
                      iconSize: 20,
                    ),
                    onPressed: () => _push(context, const ProfileQrScreen()),
                  ),
                ),
              ),
            const LuxurySectionLabel(
              'Identity & Security',
              padding: EdgeInsets.fromLTRB(6, 14, 6, 8),
            ),
            LuxuryCard(
              child: Column(
                children: [
                  _Tile(
                    icon: Icons.qr_code_scanner_rounded,
                    gold: true,
                    title: 'QR Code & Scanner',
                    subtitle: 'Show your QR code or scan a friend QR',
                    onTap: () => _push(context, const QrScannerScreen()),
                  ),
                  _Tile(
                    icon: Icons.key_outlined,
                    title: 'Account',
                    subtitle: 'Security notifications, PIN, quick unlock, password',
                    onTap: () => _push(context, const AccountSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.lock_outline_rounded,
                    title: 'Privacy',
                    subtitle: 'Last seen, status privacy, disappearing timer, app lock',
                    onTap: () => _push(context, const PrivacySettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.devices_rounded,
                    title: 'Linked devices',
                    subtitle:
                        '${deps.settingsService.linkedDevices.length} companion device(s)',
                    onTap: () => _push(context, const LinkedDevicesScreen()),
                  ),
                ],
              ),
            ),
            const LuxurySectionLabel(
              'Experience & Aesthetics',
              padding: EdgeInsets.fromLTRB(6, 16, 6, 8),
            ),
            LuxuryCard(
              child: Column(
                children: [
                  _Tile(
                    icon: Icons.palette_outlined,
                    gold: true,
                    title: 'Appearance & Chats',
                    subtitle: 'Day/Night theme, wallpaper, bubble style, font size',
                    onTap: () => _push(context, const ChatsSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.view_list_outlined,
                    title: 'Chat list',
                    subtitle: 'Custom lists, filters, keep chats archived',
                    onTap: () => _push(context, const ChatListSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                    subtitle: 'Message, group, ringtone & status alert tones',
                    onTap: () =>
                        _push(context, const NotificationsSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.data_usage_rounded,
                    title: 'Storage and data',
                    subtitle: 'Network usage, auto-download, HD upload, proxy',
                    onTap: () => _push(context, const StorageSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.accessibility_new_rounded,
                    title: 'Accessibility',
                    subtitle: 'Contrast, reduce animations, touch targets, captions',
                    onTap: () =>
                        _push(context, const AccessibilitySettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.language_rounded,
                    title: 'Languages',
                    subtitle: '${s.appLanguage} · Auto-translate',
                    onTap: () => _push(context, const LanguagesSettingsScreen()),
                  ),
                ],
              ),
            ),
            const LuxurySectionLabel(
              'Atelier Membership & Tools',
              padding: EdgeInsets.fromLTRB(6, 16, 6, 8),
            ),
            LuxuryCard(
              child: Column(
                children: [
                  _Tile(
                    icon: Icons.workspace_premium_outlined,
                    gold: true,
                    title: 'Subscriptions',
                    subtitle: s.subscriptionTier == 'pro'
                        ? 'HashChat Pro Active'
                        : 'Manage tiers & supporter badges',
                    onTap: () =>
                        _push(context, const SubscriptionsSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.smart_toy_outlined,
                    title: 'Agents',
                    subtitle: 'AI chat assistants, summaries & tone',
                    onTap: () => _push(context, const AgentsSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.campaign_outlined,
                    title: 'Event broadcast',
                    subtitle: 'Broadcast lists & event announcements',
                    onTap: () => _push(context, const EventBroadcastScreen()),
                  ),
                  _Tile(
                    icon: Icons.family_restroom_rounded,
                    title: 'Parental controls',
                    subtitle: s.parentalEnabled
                        ? 'Guardian PIN active'
                        : 'Supervision & filters',
                    onTap: () =>
                        _push(context, const ParentalControlsScreen()),
                  ),
                  _Tile(
                    icon: Icons.star_outline_rounded,
                    title: 'Starred messages',
                    subtitle: 'Saved important messages',
                    onTap: () => _push(context, const StarredMessagesScreen()),
                  ),
                ],
              ),
            ),
            const LuxurySectionLabel(
              'Support & Session',
              padding: EdgeInsets.fromLTRB(6, 16, 6, 8),
            ),
            LuxuryCard(
              child: Column(
                children: [
                  _Tile(
                    icon: Icons.system_update_outlined,
                    title: 'App updates',
                    subtitle: 'HashChat v1.0.0 · Update alert preferences',
                    onTap: () =>
                        _push(context, const AppUpdatesSettingsScreen()),
                  ),
                  _Tile(
                    icon: Icons.share_outlined,
                    title: 'Invite a friend',
                    subtitle: 'Share @handle & QR code',
                    onTap: () => _push(context, const InviteFriendScreen()),
                  ),
                  _Tile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & feedback',
                    subtitle: 'Help Center FAQ, bug reports & terms',
                    onTap: () => _push(context, const HelpFeedbackScreen()),
                  ),
                  _Tile(
                    icon: Icons.info_outline_rounded,
                    title: 'App Info',
                    subtitle: 'Version 1.0.0 (Build 1)',
                    onTap: () => _push(context, const AppInfoScreen()),
                  ),
                  ListTile(
                    leading: const LuxuryIconBadge(
                      icon: Icons.logout_rounded,
                      danger: true,
                      size: 38,
                      iconSize: 19,
                    ),
                    title: const Text(
                      'Log out',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () async {
                      await deps.notificationService.clearBackgroundConfig();
                      await deps.notificationService.stopNativeKeepAlive();
                      await deps.chatService.clearMemory();
                      deps.settingsService.clearMemory();
                      deps.statusService.clearMemory();
                      deps.roomService.clearMemory();
                      await deps.authService.logout();
                      if (context.mounted) {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        );

        if (embedded) return listBody;
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: FuturisticAmbientBackground(child: listBody),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.gold = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: LuxuryIconBadge(
        icon: icon,
        gold: gold,
        size: 38,
        iconSize: 19,
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, size: 18),
    );
  }
}
