import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/profile/screens/profile_qr_screen.dart';

class InviteFriendScreen extends StatelessWidget {
  const InviteFriendScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).authService.currentUser;
    final handle = user?.handle ?? 'hashchat';

    return Scaffold(
      appBar: AppBar(title: const Text('Invite a friend')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.purpleTintLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.alternate_email_rounded,
                  size: 44,
                  color: AppColors.purplePrimary,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Share Your HashChat @handle',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  '@$handle',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.purplePrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(
              Icons.send_rounded,
              color: AppColors.purplePrimary,
            ),
            title: const Text('Share @handle via apps'),
            subtitle: const Text('Ask friends to find you in HashChat'),
            onTap: () => SharePlus.instance.share(
              ShareParams(
                text: 'Add me on HashChat! Search my exact handle: @$handle',
              ),
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.copy_rounded,
              color: AppColors.purplePrimary,
            ),
            title: const Text('Copy @handle'),
            onTap: () {
              Clipboard.setData(ClipboardData(text: '@$handle'));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('@handle copied')),
              );
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.qr_code_2_rounded,
              color: AppColors.purplePrimary,
            ),
            title: const Text('Show My QR Code'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileQrScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
