import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class LanguagesSettingsScreen extends StatelessWidget {
  const LanguagesSettingsScreen({super.key});

  static const _languages = [
    ('English', 'Device default · LTR'),
    ('Urdu (اردو)', 'RTL interface & bilingual preview'),
    ('Arabic (العربية)', 'RTL script support'),
    ('Hindi (हिन्दी)', 'Regional script support'),
    ('Spanish (Español)', 'Latin script support'),
  ];

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('App languages')),
          body: ListView(
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.translate_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Auto-translate incoming messages'),
                subtitle: const Text('Translate messages to preferred language'),
                value: s.autoTranslateChats,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(autoTranslateChats: v),
                ),
              ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'SELECT LANGUAGE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.purplePrimary,
                  ),
                ),
              ),
              RadioGroup<String>(
                groupValue: s.appLanguage,
                onChanged: (v) {
                  if (v != null) {
                    deps.settingsService.updateSettings(
                      myId,
                      s.copyWith(appLanguage: v),
                    );
                  }
                },
                child: Column(
                  children: _languages
                      .map(
                        (item) => RadioListTile<String>(
                          value: item.$1,
                          activeColor: AppColors.purplePrimary,
                          title: Text(item.$1),
                          subtitle: Text(item.$2),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
