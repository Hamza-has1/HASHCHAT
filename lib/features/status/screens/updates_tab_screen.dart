import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/rooms/screens/create_room_screen.dart';
import 'package:hashchat_supabase/features/rooms/screens/room_detail_screen.dart';
import 'package:hashchat_supabase/features/status/models/status_model.dart';
import 'package:hashchat_supabase/features/status/screens/status_composer_screen.dart';
import 'package:hashchat_supabase/features/status/screens/status_viewer_screen.dart';

class UpdatesTabScreen extends StatelessWidget {
  const UpdatesTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final me = deps.authService.currentUser;
    final myId = me?.id ?? '';

    return AnimatedBuilder(
      animation: Listenable.merge([
        deps.statusService,
        deps.roomService,
        deps.settingsService,
        deps.chatService,
        deps.authService,
      ]),
      builder: (context, _) {
        final allowStatuses = deps.settingsService.settings.allowStatuses;
        final myStatuses = deps.statusService.myStatuses(myId);
        final peerGroups = deps.statusService.peerStatusGroups(myId);
        final channels = deps.roomService.channels;

        return RefreshIndicator(
          color: AppColors.purpleBright,
          onRefresh: () async {
            await deps.statusService.refreshStatuses();
            await deps.roomService.refreshRooms();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            children: [
              if (!allowStatuses)
                LuxuryCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: const Row(
                    children: [
                      LuxuryIconBadge(
                        icon: Icons.info_outline_rounded,
                        gold: true,
                        size: 34,
                        iconSize: 18,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Status service is currently unavailable by Admin.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 2, 6),
                child: Row(
                  children: [
                    const LuxurySectionLabel(
                      'Status Stories',
                      padding: EdgeInsets.zero,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Camera Status',
                      onPressed: () {
                        if (!allowStatuses) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Status service is disabled by Admin.'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StatusComposerScreen(
                              initialKind: StatusMediaKind.image,
                              autoPickSource: ImageSource.camera,
                            ),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.photo_camera_outlined,
                        color: isDark
                            ? AppColors.purpleSoft
                            : AppColors.purplePrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Gallery Status',
                      onPressed: () {
                        if (!allowStatuses) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Status service is disabled by Admin.'),
                            ),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StatusComposerScreen(
                              initialKind: StatusMediaKind.image,
                              autoPickSource: ImageSource.gallery,
                            ),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.photo_library_outlined,
                        color: isDark
                            ? AppColors.purpleSoft
                            : AppColors.purplePrimary,
                      ),
                    ),
                  ],
                ),
              ),
              LuxuryCard(
                gilded: myStatuses.isNotEmpty,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  onTap: () {
                    if (myStatuses.isNotEmpty) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              StatusViewerScreen(statuses: myStatuses),
                        ),
                      );
                    } else {
                      if (!allowStatuses) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Status service is disabled by Admin.'),
                          ),
                        );
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const StatusComposerScreen(),
                        ),
                      );
                    }
                  },
                  leading: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      UserAvatar(
                        displayName: me?.displayName ?? 'Me',
                        colorHex: me?.avatarColor ?? '#4E1380',
                        radius: 24,
                        gildedRing: myStatuses.isNotEmpty,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            gradient: AppColors.heroGradient,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkCard
                                  : AppColors.lightCard,
                              width: 1.8,
                            ),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 13,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  title: const Text(
                    'My Status',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    myStatuses.isEmpty
                        ? 'Tap to add photo, video or text (24h auto-delete)'
                        : '${myStatuses.length} active · ${myStatuses.first.remainingLabel}',
                  ),
                  trailing: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const StatusComposerScreen(),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: isDark
                          ? AppColors.champagneLight
                          : AppColors.purplePrimary,
                    ),
                    child: const Text(
                      'Add',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              if (peerGroups.isNotEmpty) ...[
                const LuxurySectionLabel(
                  'Recent Updates (24H)',
                  padding: EdgeInsets.fromLTRB(6, 18, 6, 8),
                ),
                LuxuryCard(
                  child: Column(
                    children: peerGroups.entries.map((entry) {
                      final items = entry.value;
                      final first = items.first;
                      final livePeer = deps.chatService.peerForUid(first.userId);
                      final ownerName = livePeer?.displayName ?? first.ownerName;
                      final ownerColor =
                          livePeer?.avatarColor ?? first.ownerColorHex;
                      final allViewed = items.every((s) => s.viewedByMe);
                      return ListTile(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StatusViewerScreen(statuses: items),
                          ),
                        ),
                        leading: UserAvatar(
                          displayName: ownerName,
                          colorHex: ownerColor,
                          radius: 22,
                          gildedRing: !allViewed,
                        ),
                        title: Text(
                          ownerName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${DateFormat('HH:mm').format(first.createdAt.toLocal())} · ${items.length} update(s) · ${first.remainingLabel}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                      );
                    }).toList(),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 18, 2, 6),
                child: Row(
                  children: [
                    const LuxurySectionLabel(
                      'Channels',
                      padding: EdgeInsets.zero,
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CreateRoomScreen(
                            initialKind: RoomKind.channel,
                          ),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: isDark
                            ? AppColors.purpleSoft
                            : AppColors.purplePrimary,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text(
                        'New Channel',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              if (channels.isEmpty)
                LuxuryCard(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Follow or create public HashChat Channels for real-time updates.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                )
              else
                ...channels.map(
                  (room) => LuxuryCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RoomDetailScreen(room: room),
                        ),
                      ),
                      leading: UserAvatar(
                        displayName: room.title,
                        colorHex: room.avatarColor,
                        radius: 22,
                        gildedRing: true,
                      ),
                      title: Text(
                        room.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        room.description.isEmpty
                            ? '${room.memberIds.length} followers · Public Channel'
                            : room.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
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
