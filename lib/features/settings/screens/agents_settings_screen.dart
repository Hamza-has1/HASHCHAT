import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class AgentsSettingsScreen extends StatelessWidget {
  const AgentsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Agents & Automation')),
          body: ListView(
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.smart_toy_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Enable HashChat AI Agents'),
                subtitle: const Text(
                  'Quick reply suggestions & voice note summaries',
                ),
                value: s.aiAssistantEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(aiAssistantEnabled: v),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.record_voice_over_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Agent response tone'),
                subtitle: Text(s.agentReplyTone),
                trailing: DropdownButton<String>(
                  value: s.agentReplyTone,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(
                      value: 'Helpful & Concise',
                      child: Text('Concise'),
                    ),
                    DropdownMenuItem(
                      value: 'Formal Professional',
                      child: Text('Formal'),
                    ),
                    DropdownMenuItem(
                      value: 'Friendly Casual',
                      child: Text('Casual'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      deps.settingsService.updateSettings(
                        myId,
                        s.copyWith(agentReplyTone: v),
                      );
                    }
                  },
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.summarize_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Auto-summarize long unread threads'),
                value: s.autoSummarizeUnread,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(autoSummarizeUnread: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Share recent chat context with Agent'),
                subtitle: const Text('Off keeps prompts strictly isolated'),
                value: s.agentShareContext,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(agentShareContext: v),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
