import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/profile/screens/qr_scanner_screen.dart';

class LinkedDevicesScreen extends StatelessWidget {
  const LinkedDevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    return AnimatedBuilder(
      animation: deps.settingsService,
      builder: (context, _) {
        final devices = deps.settingsService.linkedDevices;
        return Scaffold(
          appBar: AppBar(title: const Text('Linked devices')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.purpleTintLight,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.purplePrimary),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.devices_rounded,
                      size: 46,
                      color: AppColors.purplePrimary,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Use HashChat on Web, Desktop & Companion Devices',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              const QrScannerScreen(forLinkedDevice: true),
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.purplePrimary,
                        foregroundColor: AppColors.white,
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text('Link a device'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text(
                    'DEVICE STATUS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.purplePrimary,
                    ),
                  ),
                  const Spacer(),
                  if (devices.isNotEmpty)
                    TextButton(
                      onPressed: () =>
                          deps.settingsService.unlinkAllDevices(myId),
                      child: const Text('Log out all'),
                    ),
                ],
              ),
              if (devices.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No companion devices linked yet.'),
                )
              else
                ...devices.map(
                  (d) => Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.laptop_mac_rounded,
                        color: AppColors.purplePrimary,
                      ),
                      title: Text(
                        d.deviceName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${d.platform} · Active ${DateFormat('dd MMM, HH:mm').format(d.lastActiveAt.toLocal())}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Unlink device',
                        icon: const Icon(Icons.logout_rounded),
                        onPressed: () =>
                            deps.settingsService.unlinkDevice(myId, d.id),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
