import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/rooms/screens/create_room_screen.dart';
import 'package:hashchat_supabase/features/rooms/screens/room_detail_screen.dart';

class EventBroadcastScreen extends StatelessWidget {
  const EventBroadcastScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Event broadcasts & Lists')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const CreateRoomScreen(
              initialKind: RoomKind.broadcast,
            ),
          ),
        ),
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('New Broadcast'),
      ),
      body: AnimatedBuilder(
        animation: deps.roomService,
        builder: (_, _) {
          final items = deps.roomService.broadcasts;
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.campaign_outlined,
                      size: 56,
                      color: AppColors.purplePrimary,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No Event Broadcast lists yet',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Create a broadcast list to send event updates and announcements to multiple contacts at once.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = items[i];
              return ListTile(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => RoomDetailScreen(room: r)),
                ),
                leading: UserAvatar(
                  displayName: r.title,
                  colorHex: r.avatarColor,
                  radius: 22,
                ),
                title: Text(
                  r.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${r.memberIds.length} recipient(s) · ${r.description}'),
                trailing: const Icon(Icons.chevron_right_rounded),
              );
            },
          );
        },
      ),
    );
  }
}
