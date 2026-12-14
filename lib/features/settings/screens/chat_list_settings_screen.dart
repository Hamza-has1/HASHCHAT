import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class ChatListSettingsScreen extends StatefulWidget {
  const ChatListSettingsScreen({super.key});

  @override
  State<ChatListSettingsScreen> createState() => _ChatListSettingsScreenState();
}

class _ChatListSettingsScreenState extends State<ChatListSettingsScreen> {
  final _newListCtrl = TextEditingController();

  @override
  void dispose() {
    _newListCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCustomList() async {
    final name = _newListCtrl.text.trim();
    if (name.isEmpty) return;
    _newListCtrl.clear();
    final deps = AppScope.of(context);
    final myId = deps.authService.currentUser?.id ?? '';
    final cur = deps.settingsService.settings;
    if (cur.customChatLists.contains(name)) return;
    await deps.settingsService.updateSettings(
      myId,
      cur.copyWith(customChatLists: [...cur.customChatLists, name]),
    );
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
          appBar: AppBar(title: const Text('Chat list & Filters')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                secondary: const Icon(
                  Icons.archive_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Keep chats archived'),
                subtitle: const Text(
                  'Archived chats remain archived when new messages arrive',
                ),
                value: s.keepChatsArchived,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(keepChatsArchived: v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(
                  Icons.view_agenda_outlined,
                  color: AppColors.purplePrimary,
                ),
                title: const Text('Compact chat rows'),
                subtitle: const Text('Fit more conversations per screen'),
                value: s.compactChatList,
                activeThumbColor: AppColors.purplePrimary,
                onChanged: (v) => deps.settingsService.updateSettings(
                  myId,
                  s.copyWith(compactChatList: v),
                ),
              ),
              const Divider(height: 24),
              const Text(
                'CUSTOM LISTS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.purplePrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newListCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Create list (e.g. Clients, Friends)',
                      ),
                      onSubmitted: (_) => _addCustomList(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addCustomList,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.purplePrimary,
                      foregroundColor: AppColors.white,
                    ),
                    child: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...s.customChatLists.map(
                (listName) => ListTile(
                  leading: const Icon(
                    Icons.label_outline_rounded,
                    color: AppColors.purplePrimary,
                  ),
                  title: Text(listName),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () {
                      final next = s.customChatLists
                          .where((e) => e != listName)
                          .toList();
                      deps.settingsService.updateSettings(
                        myId,
                        s.copyWith(customChatLists: next),
                      );
                    },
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
