import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/theme/app_theme.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/profile/screens/qr_scanner_screen.dart';

class ProfileQrScreen extends StatelessWidget {
  const ProfileQrScreen({super.key, this.handle, this.displayName, this.colorHex});

  final String? handle;
  final String? displayName;
  final String? colorHex;

  @override
  Widget build(BuildContext context) {
    final me = AppScope.of(context).authService.currentUser;
    final h = handle ?? me?.handle ?? 'user';
    final name = displayName ?? me?.displayName ?? 'HashChat User';
    final color = colorHex ?? me?.avatarColor ?? '#4E1380';

    return Scaffold(
      appBar: AppBar(
        title: const Text('My QR Code'),
        actions: [
          IconButton(
            tooltip: 'Scan QR',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const QrScannerScreen()),
            ),
          ),
        ],
      ),
      body: FuturisticAmbientBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                LuxuryEntrance(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.purplePrimary.withValues(alpha: 0.14),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const LuxuryGoldBadge(
                          label: 'HASHCHAT ATELIER PASS',
                          icon: Icons.verified_rounded,
                        ),
                        const SizedBox(height: 16),
                        UserAvatar(
                          displayName: name,
                          colorHex: color,
                          radius: 34,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          name,
                          style: const TextStyle(
                            fontFamily: AppTheme.displayFont,
                            color: AppColors.black,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@$h',
                          style: const TextStyle(
                            color: AppColors.purplePrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 20),
                        QrImageView(
                          data: '@$h',
                          version: QrVersions.auto,
                          size: 210,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.circle,
                            color: AppColors.purplePrimary,
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.circle,
                            color: AppColors.darkBackground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: LuxuryButton(
                        label: 'Copy @handle',
                        icon: Icons.copy_rounded,
                        outlined: true,
                        height: 50,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: '@$h'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('@handle copied')),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: LuxuryButton(
                        label: 'Scan QR',
                        icon: Icons.qr_code_scanner_rounded,
                        gold: true,
                        height: 50,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const QrScannerScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
