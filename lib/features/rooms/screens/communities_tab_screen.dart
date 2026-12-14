import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';
import 'package:hashchat_supabase/features/rooms/screens/create_room_screen.dart';
import 'package:hashchat_supabase/features/rooms/screens/room_detail_screen.dart';

class CommunitiesTabScreen extends StatelessWidget {
  const CommunitiesTabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: deps.roomService,
      builder: (context, _) {
        final communities = deps.roomService.communities;
        final groups = deps.roomService.groups;

        return RefreshIndicator(
          color: AppColors.purpleBright,
          onRefresh: () => deps.roomService.refreshRooms(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 96),
            children: [
              LuxuryCard(
                gilded: true,
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CreateRoomScreen(
                        initialKind: RoomKind.community,
                      ),
                    ),
                  ),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: AppColors.heroGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.groups_rounded,
                      color: AppColors.white,
                      size: 25,
                    ),
                  ),
                  title: const Text(
                    'New community',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  subtitle: const Text(
                    'Bring topic-based Groups & announcements together',
                  ),
                  trailing: const LuxuryIconBadge(
                    icon: Icons.add_rounded,
                    gold: true,
                    size: 34,
                    iconSize: 18,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (communities.isEmpty)
                LuxuryCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const LuxuryIconBadge(
                        icon: Icons.hub_outlined,
                        gold: true,
                        size: 56,
                        iconSize: 28,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Stay connected with Communities & Groups',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Create a Community or Group to message multiple members in real time.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      LuxuryButton(
                        label: 'Create New Group',
                        icon: Icons.group_add_rounded,
                        outlined: true,
                        height: 46,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CreateRoomScreen(
                              initialKind: RoomKind.group,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                const LuxurySectionLabel(
                  'Your Communities',
                  padding: EdgeInsets.fromLTRB(6, 4, 6, 8),
                ),
                ...communities.map((c) {
                  final linked = groups
                      .where((g) => g.parentCommunityId == c.id)
                      .toList();
                  return LuxuryCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => RoomDetailScreen(room: c),
                            ),
                          ),
                          leading: UserAvatar(
                            displayName: c.title,
                            colorHex: c.avatarColor,
                            radius: 22,
                            gildedRing: true,
                          ),
                          title: Text(
                            c.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            c.description.isEmpty
                                ? '${c.memberIds.length} members · Community Announcements'
                                : c.description,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                        ),
                        if (linked.isNotEmpty)
                          ...linked.map(
                            (g) => ListTile(
                              dense: true,
                              leading: const LuxuryIconBadge(
                                icon: Icons.tag_rounded,
                                size: 32,
                                iconSize: 16,
                              ),
                              title: Text(g.title),
                              trailing: Text(
                                '${g.memberIds.length}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RoomDetailScreen(room: g),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
              if (groups.isNotEmpty) ...[
                const LuxurySectionLabel(
                  'Groups',
                  padding: EdgeInsets.fromLTRB(6, 12, 6, 8),
                ),
                ...groups.map(
                  (g) => LuxuryCard(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RoomDetailScreen(room: g),
                        ),
                      ),
                      leading: UserAvatar(
                        displayName: g.title,
                        colorHex: g.avatarColor,
                        radius: 22,
                      ),
                      title: Text(
                        g.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        g.description.isEmpty
                            ? '${g.memberIds.length} participants'
                            : g.description,
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
