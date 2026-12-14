import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class SubscriptionsSettingsScreen extends StatelessWidget {
  const SubscriptionsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Subscriptions')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.purplePrimary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CURRENT PLAN',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.subscriptionTier == 'pro'
                          ? 'HashChat Pro Active'
                          : 'HashChat Standard (Free)',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Unlimited real-time chats, HD calls, 24h photo/video status & custom channels.',
                      style: TextStyle(color: AppColors.white, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              RadioGroup<String>(
                groupValue: s.subscriptionTier,
                onChanged: (v) {
                  if (v != null) {
                    deps.settingsService.updateSettings(
                      myId,
                      s.copyWith(subscriptionTier: v),
                    );
                  }
                },
                child: const Column(
                  children: [
                    RadioListTile<String>(
                      value: 'free',
                      activeColor: AppColors.purplePrimary,
                      title: Text('Standard Tier (Free)'),
                      subtitle: Text('Full messaging, calling & status features'),
                    ),
                    RadioListTile<String>(
                      value: 'pro',
                      activeColor: AppColors.purplePrimary,
                      title: Text('Creator & Pro Channels Tier'),
                      subtitle: Text('Priority channel badges & broadcast tools'),
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.verified_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Show supporter badge on Channels'),
                value: s.creatorBadgeEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(creatorBadgeEnabled: v),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
