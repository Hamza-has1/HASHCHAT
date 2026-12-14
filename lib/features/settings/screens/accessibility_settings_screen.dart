import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class AccessibilitySettingsScreen extends StatelessWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Accessibility')),
          body: ListView(
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.contrast_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Increase contrast'),
                subtitle: const Text('Crisper pure monochrome & purple borders'),
                value: s.highContrast,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(highContrast: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.motion_photos_off_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Reduce animations'),
                subtitle: const Text('Minimize transitions and motion effects'),
                value: s.reduceAnimations,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(reduceAnimations: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.touch_app_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Larger touch targets'),
                subtitle: const Text('Increase action button padding in chats'),
                value: s.largeTouchTargets,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(largeTouchTargets: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.subtitles_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Voice note labels & captions'),
                subtitle: const Text('Show readable transcripts & duration labels'),
                value: s.voiceCaptionsEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(voiceCaptionsEnabled: v),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
