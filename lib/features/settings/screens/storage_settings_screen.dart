import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class StorageSettingsScreen extends StatefulWidget {
  const StorageSettingsScreen({super.key});

  @override
  State<StorageSettingsScreen> createState() => _StorageSettingsScreenState();
}

class _StorageSettingsScreenState extends State<StorageSettingsScreen> {
  int _fileCount = 0;
  int _totalBytes = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshCacheStats());
  }

  Future<void> _refreshCacheStats() async {
    final res = await AppScope.of(context).mediaService.inspectLocalCache();
    if (!mounted) return;
    setState(() {
      _fileCount = res.fileCount;
      _totalBytes = res.totalBytes;
      _loading = false;
    });
  }

  Future<void> _clearCache() async {
    await AppScope.of(context).mediaService.clearLocalCache();
    await _refreshCacheStats();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Media cache cleared')),
      );
    }
  }

  Future<void> _editProxy(String myId, String currentProxy) async {
    final deps = AppScope.of(context);
    final ctrl = TextEditingController(text: currentProxy);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Proxy Host & Port'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'e.g. proxy.example:8080'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (res != null) {
      await deps.settingsService.updateSettings(
        myId,
        deps.settingsService.settings.copyWith(proxyHost: res),
      );
    }
  }

  String _formatBytes(int b) {
    if (b < 1024) return '$b B';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(1)} KB';
    return '${(b / (1024 * 1024)).toStringAsFixed(2)} MB';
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
          appBar: AppBar(title: const Text('Storage and data')),
          body: ListView(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Text(
                  'MEDIA STORAGE SAVER',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.purplePrimary,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.cloud_upload_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Cloud Chat Backup & Export'),
                subtitle: Text(
                  '${deps.chatService.conversations.length} conversation(s) ready to export',
                ),
                trailing: FilledButton(
                  onPressed: () {
                    final buf = StringBuffer()
                      ..writeln('HashChat Backup Snapshot')
                      ..writeln('Date: ${DateTime.now().toIso8601String()}');
                    for (final c in deps.chatService.conversations) {
                      buf.writeln(
                        deps.chatService.exportConversationText(c.id),
                      );
                    }
                    Clipboard.setData(ClipboardData(text: buf.toString()));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Full chat backup exported to clipboard'),
                      ),
                    );
                  },
                  child: const Text('Export'),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.cleaning_services_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Manage local media cache'),
                subtitle: Text(
                  _loading
                      ? 'Calculating...'
                      : '$_fileCount cached files · ${_formatBytes(_totalBytes)}',
                ),
                trailing: OutlinedButton(
                  onPressed: _fileCount > 0 ? _clearCache : null,
                  child: const Text('Clear'),
                ),
              ),
              SwitchListTile(
                title: const Text('Use less data for calls'),
                subtitle: const Text('Reduce WebRTC media bitrate on slow connections'),
                value: s.useLessDataForCalls,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(useLessDataForCalls: v),
                ),
              ),
              ListTile(
                title: const Text('Media upload quality'),
                trailing: DropdownButton<String>(
                  value: s.mediaUploadQuality,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'standard', child: Text('Standard')),
                    DropdownMenuItem(value: 'hd', child: Text('HD quality')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      deps.settingsService.updateSettings(
                        myId,
                        s.copyWith(mediaUploadQuality: v),
                      );
                    }
                  },
                ),
              ),
              const Divider(),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  'MEDIA AUTO-DOWNLOAD',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.purplePrimary,
                  ),
                ),
              ),
              SwitchListTile(
                title: const Text('When using mobile data'),
                value: s.autoDownloadMobile,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(autoDownloadMobile: v),
                ),
              ),
              SwitchListTile(
                title: const Text('When connected on Wi-Fi'),
                value: s.autoDownloadWifi,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(autoDownloadWifi: v),
                ),
              ),
              SwitchListTile(
                title: const Text('When roaming'),
                value: s.autoDownloadRoaming,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(autoDownloadRoaming: v),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(
                  Icons.dns_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Proxy settings'),
                subtitle: Text(
                  s.proxyHost.isEmpty ? 'Off' : s.proxyHost,
                ),
                onTap: () => _editProxy(myId, s.proxyHost),
              ),
              const ListTile(
                leading: Icon(
                  Icons.looks_one_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: Text('View-Once Auto-Delete'),
                subtitle: Text(
                  'View-once photos and videos are automatically scrubbed after viewing.',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
