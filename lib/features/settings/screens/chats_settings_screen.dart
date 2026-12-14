import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class ChatsSettingsScreen extends StatelessWidget {
  const ChatsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconClr = isDark ? AppColors.white : AppColors.purplePrimary;

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Appearance & Chats')),
          body: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Text(
                  'Theme',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: iconClr,
                  ),
                ),
              ),
              for (final opt in const [
                ('system', 'System Default'),
                ('light', 'Day Mode'),
                ('dark', 'Night Mode'),
              ])
                ListTile(
                  leading: Icon(
                    opt.$1 == 'dark'
                        ? Icons.dark_mode_outlined
                        : (opt.$1 == 'light'
                            ? Icons.light_mode_outlined
                            : Icons.brightness_auto_outlined),
                    color: iconClr,
                  ),
                  title: Text(opt.$2),
                  trailing: s.themeMode == opt.$1
                      ? Icon(Icons.check_circle_rounded, color: iconClr)
                      : null,
                  onTap: () => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(themeMode: opt.$1),
                  ),
                ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'Chat Wallpaper',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: iconClr,
                  ),
                ),
              ),
              for (final wp in const [
                ('classic', 'Classic'),
                ('royal', 'Purple'),
                ('obsidian', 'Dark Monochrome'),
              ])
                ListTile(
                  leading: Icon(Icons.wallpaper_rounded, color: iconClr),
                  title: Text(wp.$2),
                  trailing: s.wallpaperStyle == wp.$1
                      ? Icon(Icons.check_circle_rounded, color: iconClr)
                      : null,
                  onTap: () => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(wallpaperStyle: wp.$1),
                  ),
                ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'Chat Layout',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: iconClr,
                  ),
                ),
              ),
              ListTile(
                title: const Text('Message bubble style'),
                trailing: DropdownButton<String>(
                  value: s.bubbleStyle,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'rounded', child: Text('Rounded')),
                    DropdownMenuItem(value: 'sharp', child: Text('Crisp Box')),
                    DropdownMenuItem(value: 'minimal', child: Text('Minimal')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      deps.settingsService.updateSettings(
                        myId,
                        s.copyWith(bubbleStyle: v),
                      );
                    }
                  },
                ),
              ),
              SwitchListTile(
                title: const Text('Compact chat list'),
                value: s.compactChatList,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(compactChatList: v),
                ),
              ),
              SwitchListTile(
                title: const Text('Enter is send'),
                subtitle: const Text('Keyboard Enter key sends the message'),
                value: s.enterIsSend,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(enterIsSend: v),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'Font Size',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: iconClr,
                  ),
                ),
              ),
              for (final sz in const ['small', 'medium', 'large'])
                ListTile(
                  title: Text(sz[0].toUpperCase() + sz.substring(1)),
                  trailing: s.fontSize == sz
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.purplePrimary,
                        )
                      : null,
                  onTap: () => deps.settingsService.updateSettings(
                    myId,
                    s.copyWith(fontSize: sz),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
