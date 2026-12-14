import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class ParentalControlsScreen extends StatelessWidget {
  const ParentalControlsScreen({super.key});

  Future<void> _setGuardianPin(BuildContext context, String myId) async {
    final deps = AppScope.of(context);
    final ctrl = TextEditingController(
      text: deps.settingsService.settings.parentalPin,
    );
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Guardian PIN (4-6 digits)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(hintText: 'Enter Guardian PIN'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Save PIN'),
          ),
        ],
      ),
    );
    if (pin != null && pin.isNotEmpty) {
      await deps.settingsService.updateSettings(
        myId,
        deps.settingsService.settings.copyWith(
          parentalEnabled: true,
          parentalPin: pin,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Parental controls')),
          body: ListView(
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.family_restroom_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Enable Parental Supervision'),
                subtitle: Text(
                  s.parentalEnabled ? 'Protected by Guardian PIN' : 'Off',
                ),
                value: s.parentalEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(parentalEnabled: v),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.pin_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Guardian PIN Lock'),
                subtitle: Text(
                  s.parentalPin.isEmpty ? 'Not configured' : 'PIN configured',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _setGuardianPin(context, myId),
              ),
              const Divider(),
              SwitchListTile(
                secondary: const Icon(
                  Icons.group_off_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Block unknown group invites'),
                value: s.restrictUnknownGroupInvites,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(restrictUnknownGroupInvites: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.campaign_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Restrict public Channels discovery'),
                value: s.restrictPublicChannels,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(restrictPublicChannels: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.blur_on_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Safe media blur filter'),
                subtitle: const Text('Blur unverified media until tapped'),
                value: s.safeMediaBlur,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(safeMediaBlur: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.no_photography_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Disable View-Once media'),
                value: s.blockViewOnceForChild,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(blockViewOnceForChild: v),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.hourglass_bottom_rounded,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Daily usage curfew'),
                subtitle: Text(
                  s.dailyScreenLimitMinutes == 0
                      ? 'Unlimited'
                      : '${s.dailyScreenLimitMinutes} minutes / day',
                ),
                trailing: DropdownButton<int>(
                  value: s.dailyScreenLimitMinutes,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('Off')),
                    DropdownMenuItem(value: 30, child: Text('30m')),
                    DropdownMenuItem(value: 60, child: Text('60m')),
                    DropdownMenuItem(value: 120, child: Text('120m')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      deps.settingsService.updateSettings(
                        myId,
                        s.copyWith(dailyScreenLimitMinutes: v),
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
