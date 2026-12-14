import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/rooms/screens/room_detail_screen.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({
    super.key,
    this.initialKind = RoomKind.group,
    this.parentCommunityId,
  });

  final RoomKind initialKind;
  final String? parentCommunityId;

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final Set<String> _selectedPeerIds = {};
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final room = await AppScope.of(context).roomService.createRoom(
            kind: widget.initialKind,
            title: title,
            description: _descCtrl.text.trim(),
            memberIds: _selectedPeerIds.toList(),
            parentCommunityId: widget.parentCommunityId,
          );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => RoomDetailScreen(room: room)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final peers = deps.chatService.conversations.map((c) => c.peer).toList();
    final label = switch (widget.initialKind) {
      RoomKind.group => 'New Group',
      RoomKind.community => 'New Community',
      RoomKind.channel => 'New Channel',
      RoomKind.broadcast => 'New Event Broadcast',
    };

    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: '$label Name',
              prefixIcon: const Icon(Icons.title_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Description / Event Note',
              prefixIcon: Icon(Icons.description_outlined),
            ),
          ),
          const SizedBox(height: 18),
          if (peers.isNotEmpty) ...[
            const Text(
              'Select Participants / Audience',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            ...peers.map((p) {
              final checked = _selectedPeerIds.contains(p.id);
              return CheckboxListTile(
                value: checked,
                activeColor: AppColors.purplePrimary,
                onChanged: (v) {
                  setState(() {
                    if (v == true) {
                      _selectedPeerIds.add(p.id);
                    } else {
                      _selectedPeerIds.remove(p.id);
                    }
                  });
                },
                title: Text(p.displayName),
                subtitle: Text('@${p.handle}'),
              );
            }),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _saving ? null : _create,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purplePrimary,
              foregroundColor: AppColors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            icon: const Icon(Icons.check_rounded),
            label: Text(
              'Create $label',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
