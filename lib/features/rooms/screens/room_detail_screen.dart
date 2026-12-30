import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';

class RoomDetailScreen extends StatefulWidget {
  const RoomDetailScreen({super.key, required this.room});

  final RoomModel room;

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  final _ctrl = TextEditingController();
  DateTime? _scheduledEventAt;
  bool _adminsOnly = false;
  String _slowMode = 'Off';

  Future<void> _openAdminControls() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Group Admin Controls',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Only Admins Can Send Messages'),
                  subtitle: const Text('Restrict posting to group moderators'),
                  value: _adminsOnly,
                  onChanged: (v) {
                    setLocal(() => _adminsOnly = v);
                    setState(() => _adminsOnly = v);
                  },
                ),
                const SizedBox(height: 6),
                const Text(
                  'Slow Mode',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: const ['Off', '10s', '30s', '1m'].map((m) {
                    return ChoiceChip(
                      label: Text(m),
                      selected: _slowMode == m,
                      onSelected: (_) {
                        setLocal(() => _slowMode = m);
                        setState(() => _slowMode = m);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppScope.of(context).roomService.loadRoomMessages(widget.room.id);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    final eventAt = _scheduledEventAt;
    setState(() => _scheduledEventAt = null);
    await AppScope.of(context).roomService.sendRoomMessage(
          roomId: widget.room.id,
          body: text,
          eventAt: eventAt,
        );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final meId = deps.authService.currentUser?.id ?? '';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: deps.roomService,
      builder: (context, _) {
        final room = deps.roomService.roomById(widget.room.id) ?? widget.room;
        final isMember = meId.isNotEmpty && room.memberIds.contains(meId);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${room.kindLabel} · ${room.memberIds.length} member(s)',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
              ],
            ),
            actions: [
              if (room.isPublic && !isMember)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilledButton.tonal(
                    onPressed: () =>
                        deps.roomService.joinPublicRoom(room.id),
                    child: const Text('Follow'),
                  ),
                ),
              IconButton(
                tooltip: 'Admin & Slow Mode',
                icon: const Icon(Icons.admin_panel_settings_outlined),
                onPressed: _openAdminControls,
              ),
              if (room.inviteCode.isNotEmpty)
                IconButton(
                  tooltip: 'Copy Invite Code',
                  icon: const Icon(Icons.link_rounded),
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: 'hashchat://room/${room.inviteCode}',
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invite link copied')),
                    );
                  },
                ),
            ],
          ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: deps.roomService,
              builder: (_, _) {
                final msgs = deps.roomService.messagesFor(widget.room.id);
                if (msgs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        widget.room.kind == RoomKind.broadcast
                            ? 'Send real-time event announcements to your audience below.'
                            : 'Start the conversation in ${widget.room.title}.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) {
                    final m = msgs[i];
                    final isMe = m.senderId == meId;
                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        constraints: const BoxConstraints(maxWidth: 300),
                        decoration: BoxDecoration(
                          color: isMe
                              ? AppColors.purplePrimary
                              : (isDark
                                  ? AppColors.darkIncomingBubble
                                  : AppColors.lightCard),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isMe)
                              Text(
                                m.senderName,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.purplePrimary,
                                ),
                              ),
                            if (m.eventAt != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  'EVENT · ${DateFormat('dd MMM, HH:mm').format(m.eventAt!.toLocal())}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isMe
                                        ? AppColors.white
                                        : AppColors.purplePrimary,
                                  ),
                                ),
                              ),
                            Text(
                              m.body,
                              style: TextStyle(
                                color: isMe
                                    ? AppColors.white
                                    : (isDark
                                        ? AppColors.white
                                        : AppColors.black),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              DateFormat('HH:mm').format(m.createdAt.toLocal()),
                              style: TextStyle(
                                fontSize: 10,
                                color: isMe
                                    ? AppColors.white.withValues(alpha: 0.78)
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_ctrl.text.endsWith('@') &&
                    deps.chatService.conversations.isNotEmpty)
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: deps.chatService.conversations
                          .map((c) => '@${c.peer.handle}')
                          .toSet()
                          .map((tag) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text(tag, style: const TextStyle(fontSize: 11.5)),
                            onPressed: () {
                              final base = _ctrl.text.substring(
                                0,
                                _ctrl.text.length - 1,
                              );
                              _ctrl.text = '$base$tag ';
                              _ctrl.selection = TextSelection.collapsed(
                                offset: _ctrl.text.length,
                              );
                              setState(() {});
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
                  child: Row(
                    children: [
                      if (widget.room.kind == RoomKind.broadcast)
                        IconButton(
                          tooltip: 'Attach Event Time',
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate:
                                  DateTime.now().add(const Duration(days: 1)),
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date != null && mounted) {
                              setState(() => _scheduledEventAt = date);
                            }
                          },
                          icon: Icon(
                            Icons.event_available_rounded,
                            color: _scheduledEventAt != null
                                ? AppColors.purplePrimary
                                : null,
                          ),
                        ),
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: widget.room.kind == RoomKind.broadcast
                                ? 'Broadcast message or event...'
                                : 'Message ${widget.room.title} (type @ to mention)...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.purplePrimary,
                          foregroundColor: AppColors.white,
                        ),
                        onPressed: _send,
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
        );
      },
    );
  }
}
