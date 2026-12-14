import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class AppUpdatesSettingsScreen extends StatelessWidget {
  const AppUpdatesSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('App updates')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.system_update_rounded,
                    color: AppColors.purplePrimary,
                    size: 32,
                  ),
                  title: const Text(
                    'HashChat v1.0.0 (Build 1)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'All WhatsApp features active · Up to date',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                secondary: const Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Update notification alerts'),
                subtitle: const Text(
                  'Notify when a new HashChat APK release is published',
                ),
                value: s.autoCheckUpdateNotifications,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(autoCheckUpdateNotifications: v),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.track_changes_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Release channel'),
                trailing: DropdownButton<String>(
                  value: s.releaseChannel,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'stable', child: Text('Stable')),
                    DropdownMenuItem(value: 'beta', child: Text('Beta')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      deps.settingsService.updateSettings(
                        myId,
                        s.copyWith(releaseChannel: v),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
