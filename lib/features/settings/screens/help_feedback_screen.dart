import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/settings/screens/app_info_screen.dart';

class HelpFeedbackScreen extends StatefulWidget {
  const HelpFeedbackScreen({super.key});

  @override
  State<HelpFeedbackScreen> createState() => _HelpFeedbackScreenState();
}

class _HelpFeedbackScreenState extends State<HelpFeedbackScreen> {
  final _feedbackCtrl = TextEditingController();

  @override
  void dispose() {
    _feedbackCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & feedback')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(
              Icons.help_outline_rounded,
              color: AppColors.purplePrimary,
            ),
            title: const Text('Help Center & FAQ'),
            subtitle: const Text('24h Status, WebRTC Calls, Linked Devices & QR'),
            onTap: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('HashChat Help Center'),
                content: const Text(
                  '• 24h Status photos/videos expire automatically after 24 hours.\n'
                  '• Share your @handle via Profile Link or QR Code.\n'
                  '• Use Read all in the top-right menu to clear unread counters.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(
              Icons.info_outline_rounded,
              color: AppColors.purplePrimary,
            ),
            title: const Text('App info & version'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AppInfoScreen()),
            ),
          ),
          const Divider(height: 24),
          const Text(
            'SEND FEEDBACK / BUG REPORT',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.purplePrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _feedbackCtrl,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Describe your issue or feature request...',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              if (_feedbackCtrl.text.trim().isEmpty) return;
              _feedbackCtrl.clear();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Feedback logged. Thank you for helping improve HashChat!'),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purplePrimary,
              foregroundColor: AppColors.white,
            ),
            icon: const Icon(Icons.send_rounded),
            label: const Text('Submit Feedback'),
          ),
        ],
      ),
    );
  }
}
