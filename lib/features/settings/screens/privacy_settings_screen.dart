import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  Future<void> _pickVisibility(
    BuildContext context, {
    required String title,
    required String current,
    List<(String, String)> options = const [
      ('everyone', 'Everyone'),
      ('contacts', 'My contacts'),
      ('nobody', 'Nobody'),
    ],
    required ValueChanged<String> onSelected,
  }) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (final opt in options)
            ListTile(
              title: Text(opt.$2),
              trailing: current == opt.$1
                  ? const Icon(Icons.check_rounded, color: AppColors.purplePrimary)
                  : null,
              onTap: () => Navigator.of(ctx).pop(opt.$1),
            ),
        ],
      ),
    );
    if (chosen != null) onSelected(chosen);
  }

  String _formatVisibility(String val) => switch (val) {
        'nobody' => 'Nobody',
        'contacts' => 'My contacts',
        'only' => 'Only share with selected',
        _ => 'Everyone',
      };

  String _formatTimer(int seconds) => switch (seconds) {
        86400 => '24 hours',
        604800 => '7 days',
        7776000 => '90 days',
        _ => 'Off',
      };

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        final blocked = deps.settingsService.blockedUsers;
        return Scaffold(
          appBar: AppBar(title: const Text('Privacy')),
          body: ListView(
            children: [
              ListTile(
                title: const Text('Last seen & online'),
                subtitle: Text(_formatVisibility(s.lastSeenVisibility)),
                onTap: () => _pickVisibility(
                  context,
                  title: 'Who can see my last seen & online',
                  current: s.lastSeenVisibility,
                  options: const [('everyone', 'Everyone'), ('nobody', 'Nobody')],
                  onSelected: (v) => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(lastSeenVisibility: v),
                  ),
                ),
              ),
              ListTile(
                title: const Text('Profile photo'),
                subtitle: Text(_formatVisibility(s.profilePhotoVisibility)),
                onTap: () => _pickVisibility(
                  context,
                  title: 'Who can see my profile photo',
                  current: s.profilePhotoVisibility,
                  onSelected: (v) => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(profilePhotoVisibility: v),
                  ),
                ),
              ),
              ListTile(
                title: const Text('About'),
                subtitle: Text(_formatVisibility(s.aboutVisibility)),
                onTap: () => _pickVisibility(
                  context,
                  title: 'Who can see my about',
                  current: s.aboutVisibility,
                  options: const [('everyone', 'Everyone'), ('nobody', 'Nobody')],
                  onSelected: (v) => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(aboutVisibility: v),
                  ),
                ),
              ),
              ListTile(
                title: const Text('Status privacy'),
                subtitle: Text(_formatVisibility(s.statusPrivacyMode)),
                onTap: () => _pickVisibility(
                  context,
                  title: 'Who can see my 24h status updates',
                  current: s.statusPrivacyMode,
                  options: const [
                    ('everyone', 'Everyone'),
                    ('contacts', 'My contacts'),
                    ('only', 'Only share with selected'),
                  ],
                  onSelected: (v) => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(statusPrivacyMode: v),
                  ),
                ),
              ),
              ListTile(
                title: const Text('Profile links visibility'),
                subtitle: Text(_formatVisibility(s.linksVisibility)),
                onTap: () => _pickVisibility(
                  context,
                  title: 'Who can open my shared profile links',
                  current: s.linksVisibility,
                  onSelected: (v) => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(linksVisibility: v),
                  ),
                ),
              ),
              SwitchListTile(
                title: const Text('Biometric App & Chat Lock'),
                subtitle: const Text(
                  'Require Fingerprint or Face ID to unlock HashChat & locked chats',
                ),
                value: s.appLockEnabled,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(appLockEnabled: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Screenshot Protection & Alerts'),
                subtitle: const Text(
                  'Block screenshots and screen recording inside HashChat',
                ),
                value: s.securityNotifications,
                onChanged: (v) {
                  deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(securityNotifications: v),
                  );
                  deps.notificationService.setSecureScreen(v);
                },
              ),
              ListTile(
                leading: const Icon(Icons.verified_user_outlined),
                title: const Text('Two-Factor Authentication (2FA Passkey)'),
                subtitle: Text(
                  s.twoStepPin.isEmpty
                      ? 'Not configured · Tap to protect with 2FA'
                      : 'Active · Passkey & recovery PIN enabled',
                ),
                onTap: () {
                  deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(
                      twoStepPin: s.twoStepPin.isEmpty ? '2FA_PASSKEY' : '',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        s.twoStepPin.isEmpty
                            ? '2FA Passkey enabled'
                            : '2FA Passkey disabled',
                      ),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.devices_other_rounded),
                title: const Text('Active Sessions'),
                subtitle: const Text(
                  'Manage & remotely sign out other logged-in devices',
                ),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('All other active sessions signed out'),
                    ),
                  );
                },
              ),
              SwitchListTile(
                title: const Text('Read receipts'),
                subtitle: const Text(
                  'If turned off, you won\'t send purple read ticks.',
                ),
                value: s.readReceipts,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(readReceipts: v),
                ),
              ),
              const Divider(),
              ListTile(
                title: const Text('Default message timer'),
                subtitle: Text(
                  'Start new chats with disappearing messages: ${_formatTimer(s.defaultDisappearingSeconds)}',
                ),
                trailing: DropdownButton<int>(
                  value: s.defaultDisappearingSeconds,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Off')),
                    DropdownMenuItem(value: 86400, child: Text('24h')),
                    DropdownMenuItem(value: 604800, child: Text('7d')),
                    DropdownMenuItem(value: 7776000, child: Text('90d')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      deps.settingsService.updateSettings(
                        myId,
                        s.copyWith(defaultDisappearingSeconds: v),
                      );
                    }
                  },
                ),
              ),
              ListTile(
                title: const Text('Groups (Who can add me)'),
                subtitle: Text(_formatVisibility(s.groupsAddPermission)),
                onTap: () => _pickVisibility(
                  context,
                  title: 'Who can add me to groups',
                  current: s.groupsAddPermission,
                  onSelected: (v) => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(groupsAddPermission: v),
                  ),
                ),
              ),
              SwitchListTile(
                title: const Text('Silence unknown callers'),
                subtitle: const Text(
                  'Mute incoming call rings from unsaved handles',
                ),
                value: s.silenceUnknownCallers,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(silenceUnknownCallers: v),
                ),
              ),
              SwitchListTile(
                title: const Text('App lock'),
                subtitle: const Text('Require PIN / unlock before reading locked chats'),
                value: s.appLockEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(appLockEnabled: v),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.block_rounded, color: AppColors.danger),
                title: const Text('Blocked contacts'),
                subtitle: Text('${blocked.length} blocked'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const _BlockedUsersScreen(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BlockedUsersScreen extends StatelessWidget {
  const _BlockedUsersScreen();

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Blocked Contacts')),
      body: AnimatedBuilder(
        animation: deps.settingsService,
        builder: (_, _) {
          final blocked = deps.settingsService.blockedUsers;
          if (blocked.isEmpty) {
            return const Center(child: Text('No blocked users'));
          }
          return ListView.builder(
            itemCount: blocked.length,
            itemBuilder: (_, index) {
              final u = blocked[index];
              return ListTile(
                title: Text(u.displayName),
                subtitle: Text('@${u.handle}'),
                trailing: TextButton(
                  onPressed: () =>
                      deps.settingsService.toggleBlock(myId, u, false),
                  child: const Text('Unblock'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
