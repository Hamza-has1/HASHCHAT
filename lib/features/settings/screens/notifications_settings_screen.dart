import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class NotificationsSettingsScreen extends StatelessWidget {
  const NotificationsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: Listenable.merge([deps.settingsService, deps.notificationService]),
      builder: (context, _) {
        final s = deps.settingsService.settings;
        final n = deps.notificationService;
        return Scaffold(
          appBar: AppBar(title: const Text('Notifications')),
          body: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Text(
                  'MESSAGES & CALL ALERTS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.purplePrimary,
                  ),
                ),
              ),
              SwitchListTile(
                title: const Text('Show message notifications'),
                subtitle: const Text(
                  'Notify immediately when new messages arrive in background or other chats.',
                ),
                value: s.notificationsEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) async {
                  if (v) await n.requestPermission();
                  await deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(notificationsEnabled: v),
                  );
                },
              ),
              SwitchListTile(
                title: const Text('Conversation tones'),
                subtitle: const Text('Play subtle sounds for sent/received messages'),
                value: s.conversationTones,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(conversationTones: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Built-in notification sound'),
                subtitle: const Text(
                  'Automatically uses your phone default notification ringtone.',
                ),
                value: n.soundEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => n.setPreferences(soundEnabled: v),
              ),
              SwitchListTile(
                title: const Text('Vibrate on message'),
                subtitle: const Text('Tactile alert for incoming chats'),
                value: n.vibrateEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => n.setPreferences(vibrateEnabled: v),
              ),
              SwitchListTile(
                title: const Text('Reaction notifications'),
                value: s.reactionNotifications,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(reactionNotifications: v),
                ),
              ),
              SwitchListTile(
                title: const Text('High-priority previews'),
                value: s.highPriorityPreviews,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(highPriorityPreviews: v),
                ),
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'GROUPS, STATUS & CALLS',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.purplePrimary,
                  ),
                ),
              ),
              SwitchListTile(
                title: const Text('Group notifications'),
                value: s.groupNotifications,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(groupNotifications: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Status & Channel updates'),
                value: s.statusNotifications,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(statusNotifications: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Incoming call ringtone'),
                subtitle: const Text('Ring on incoming WebRTC voice & video calls'),
                value: n.callRingtoneEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => n.setPreferences(callRingtoneEnabled: v),
              ),
              ListTile(
                leading: const Icon(Icons.music_note_rounded),
                title: const Text('Ringtone sound'),
                subtitle: Text(n.ringtoneName),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (ctx) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ListTile(
                          title: Text(
                            'Choose Ringtone',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        for (final tone in n.runtimeType.toString().isNotEmpty ? const ['Default HashChat Pulse', 'Classic Crystal Bell', 'Deep Cyber Chime', 'Minimal Beep'] : const <String>[])
                          ListTile(
                            leading: const Icon(Icons.audiotrack_rounded),
                            title: Text(tone),
                            trailing: n.ringtoneName == tone
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.purplePrimary,
                                  )
                                : null,
                            onTap: () async {
                              await n.setPreferences(ringtoneName: tone);
                              await deps.settingsService.updateSettings(
                                myId,
                                s.copyWith(ringtoneName: tone),
                              );
                              await n.playRingtonePreview();
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Test notification & sound'),
                subtitle: const Text('Preview built-in alert banner and sound'),
                onTap: () async {
                  await n.requestPermission();
                  await n.playForegroundCue();
                  await n.showMessageNotification(
                    conversationId: 'test_preview',
                    senderId: 'system',
                    senderName: 'HashChat Alerts',
                    messageText: 'Notification sound & banners are active!',
                    notificationsMasterEnabled: true,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
