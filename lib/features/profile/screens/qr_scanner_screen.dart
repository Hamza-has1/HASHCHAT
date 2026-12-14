import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/features/chat/screens/contact_info_screen.dart';
import 'package:hashchat_supabase/features/settings/services/settings_service.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key, this.forLinkedDevice = false});

  final bool forLinkedDevice;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final _manualCtrl = TextEditingController();
  bool _handled = false;

  @override
  void dispose() {
    _manualCtrl.dispose();
    super.dispose();
  }

  Future<void> _processCode(String raw) async {
    if (_handled || raw.trim().isEmpty) return;
    _handled = true;

    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';

    if (widget.forLinkedDevice || raw.trim().startsWith('HC_PAIR:')) {
      await deps.settingsService.linkDeviceFromCode(myId, raw);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Device linked successfully')),
      );
      Navigator.of(context).pop(true);
      return;
    }

    final handle = SettingsService.parseHandleFromInput(raw);
    if (handle == null) {
      _handled = false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unrecognized QR or profile link')),
      );
      return;
    }

    try {
      final results = await deps.chatService.searchUsers(handle);
      if (!mounted) return;
      final peer = results.where((u) => u.handle.toLowerCase() == handle).isNotEmpty
          ? results.firstWhere((u) => u.handle.toLowerCase() == handle)
          : (results.isNotEmpty ? results.first : null);
      if (peer == null) {
        _handled = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No user found for @$handle')),
        );
        return;
      }

      final conv = await deps.chatService.startDirectChat(peer);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ContactInfoScreen(peer: peer, conversationId: conv.id),
        ),
      );
    } catch (e) {
      _handled = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lookup error: $e')),
      );
    }
  }

  Future<void> _openDirectChatByManual() async {
    final text = _manualCtrl.text.trim();
    if (text.isEmpty) return;
    await _processCode(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.forLinkedDevice ? 'Pair Linked Device' : 'Scan HashChat QR',
        ),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: kIsWeb
                ? const FuturisticAmbientBackground(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: LuxuryCard(
                          gilded: true,
                          padding: EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              LuxuryIconBadge(
                                icon: Icons.qr_code_scanner_rounded,
                                gold: true,
                                size: 54,
                                iconSize: 26,
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Camera QR scanning works on mobile devices.\nPaste a @handle or pairing code below.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      MobileScanner(
                        onDetect: (capture) {
                          for (final barcode in capture.barcodes) {
                            final raw = barcode.rawValue;
                            if (raw != null && raw.isNotEmpty) {
                              _processCode(raw);
                              break;
                            }
                          }
                        },
                      ),
                      Center(
                        child: Container(
                          width: 220,
                          height: 220,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.purpleBright,
                              width: 3,
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.forLinkedDevice
                        ? 'Scan companion QR or paste device pairing code:'
                        : 'Scan QR or paste Profile Link / @handle:',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _manualCtrl,
                    decoration: InputDecoration(
                      hintText: widget.forLinkedDevice
                          ? 'HC_PAIR:Chrome Desktop'
                          : 'https://hashchat.app/u/@username',
                      prefixIcon: const Icon(Icons.link_rounded),
                    ),
                    onSubmitted: (_) => _openDirectChatByManual(),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _openDirectChatByManual,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.purplePrimary,
                      foregroundColor: AppColors.white,
                    ),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      widget.forLinkedDevice ? 'Pair Device' : 'Open Profile',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
