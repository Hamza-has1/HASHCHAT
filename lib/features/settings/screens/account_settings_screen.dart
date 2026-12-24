import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final _curCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _curCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (_curCtrl.text.length < 6 || _newCtrl.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords must be at least 6 characters')),
      );
      return;
    }
    setState(() => _saving = true);
    final ok = await AppScope.of(context).authService.changePassword(
          currentPassword: _curCtrl.text,
          newPassword: _newCtrl.text,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Password updated' : 'Incorrect current password'),
        backgroundColor: ok ? AppColors.purplePrimary : AppColors.danger,
      ),
    );
    if (ok) {
      _curCtrl.clear();
      _newCtrl.clear();
    }
  }

  Future<void> _configureTwoStepPin(String myId, String currentPin) async {
    final deps = AppScope.of(context);
    final ctrl = TextEditingController(text: currentPin);
    final nextPin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Two-step verification PIN'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(
            hintText: '6-digit PIN (leave empty to turn off)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purplePrimary,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (nextPin != null) {
      await deps.settingsService.updateSettings(
        myId,
        deps.settingsService.settings.copyWith(twoStepPin: nextPin),
      );
    }
  }

  Future<void> _showAccountInfo() async {
    final deps = AppScope.of(context);
    final user = deps.authService.currentUser;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Account Info Report'),
        content: Text(
          'Display Name: ${user?.displayName ?? ''}\n'
          'Handle: @${user?.handle ?? ''}\n'
          'Backend: Firebase Cloud (hashchat-app-live)\n'
          'Persistent Session: Active\n'
          'Language: ${deps.settingsService.settings.appLanguage}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final deps = AppScope.of(context);
    final pwdCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Permanently delete account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently deletes your @handle, profile, and Firebase Auth account. Enter your password to confirm:',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pwdCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Current password',
                prefixIcon: Icon(Icons.lock_outline_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );
    final pwd = pwdCtrl.text;
    pwdCtrl.dispose();
    if (ok == true && pwd.isNotEmpty) {
      final deleted = await deps.authService.deleteAccount(currentPassword: pwd);
      if (!mounted) return;
      if (deleted) {
        await deps.chatService.clearMemory();
        deps.settingsService.clearMemory();
        deps.statusService.clearMemory();
        deps.roomService.clearMemory();
        if (mounted) {
          Navigator.of(context).popUntil((r) => r.isFirst);
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              deps.authService.errorMessage ?? 'Could not delete account',
            ),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  Future<void> _togglePasskeyBiometric(
    String myId,
    dynamic s,
    bool enable,
  ) async {
    final deps = AppScope.of(context);
    if (!enable) {
      await deps.settingsService.updateSettings(
        myId,
        s.copyWith(passkeyEnabled: false, appLockEnabled: false),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quick Unlock turned off')),
        );
      }
      return;
    }

    final pinCtrl = TextEditingController(text: s.appLockPin);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enable Quick Unlock & Passkey'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set a 4-6 digit Quick Unlock PIN / Passkey for instant sign-in & app lock:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'Quick Unlock PIN (min 4 digits)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purplePrimary,
              foregroundColor: AppColors.white,
            ),
            onPressed: () {
              if (pinCtrl.text.trim().length < 4) return;
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Activate'),
          ),
        ],
      ),
    );
    final chosenPin = pinCtrl.text.trim();
    pinCtrl.dispose();
    if (ok == true && chosenPin.length >= 4) {
      await deps.settingsService.updateSettings(
        myId,
        s.copyWith(
          passkeyEnabled: true,
          appLockEnabled: true,
          appLockPin: chosenPin,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Quick Unlock & Passkey activated'),
            backgroundColor: AppColors.purplePrimary,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final user = deps.authService.currentUser;
    final myId = user?.id ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconClr = isDark ? AppColors.white : AppColors.purplePrimary;

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final s = deps.settingsService.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Account')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.alternate_email_rounded, color: iconClr),
                title: const Text('Registered Handle'),
                subtitle: Text('@${user?.handle ?? ''}'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.verified_user_outlined, color: iconClr),
                title: const Text('Persistent Login Active'),
                subtitle: const Text(
                  'Stay signed in across restarts until you log out.',
                ),
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.security_rounded, color: iconClr),
                title: const Text('Security notifications'),
                subtitle: const Text(
                  'Alert when safety verification codes change',
                ),
                value: s.securityNotifications,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(securityNotifications: v),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(Icons.fingerprint_rounded, color: iconClr),
                title: const Text('Passkeys & quick unlock'),
                subtitle: Text(
                  s.passkeyEnabled
                      ? 'Active · Quick Unlock PIN configured'
                      : 'Tap to set Quick Unlock passkey PIN',
                ),
                value: s.passkeyEnabled,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => _togglePasskeyBiometric(myId, s, v),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.password_rounded, color: iconClr),
                title: const Text('Two-step verification PIN'),
                subtitle: Text(
                  s.twoStepPin.isEmpty ? 'Off' : 'PIN active',
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => _configureTwoStepPin(myId, s.twoStepPin),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.description_outlined, color: iconClr),
                title: const Text('Request account info'),
                subtitle: const Text('View handle & active preferences'),
                onTap: _showAccountInfo,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.delete_outline_rounded, color: iconClr),
                title: const Text('Delete my account / Clear session'),
                onTap: _confirmDeleteAccount,
              ),
              const SizedBox(height: 14),
              Text(
                'Change Password',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _curCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Current password'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _newCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password (min 6 chars)',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _changePassword,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.purplePrimary,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Text('Update Password'),
              ),
            ],
          ),
        );
      },
    );
  }
}
