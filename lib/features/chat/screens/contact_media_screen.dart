import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';
import 'package:hashchat_supabase/features/chat/screens/media_viewer_screen.dart';
import 'package:hashchat_supabase/features/chat/widgets/voice_note_player.dart';

class ContactMediaScreen extends StatelessWidget {
  const ContactMediaScreen({
    super.key,
    required this.conversationId,
    required this.peerName,
  });

  final String conversationId;
  final String peerName;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final meId = deps.authService.currentUser?.id ?? '';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('$peerName · Media'),
          bottom: const TabBar(
            indicatorColor: AppColors.purplePrimary,
            labelColor: AppColors.purplePrimary,
            tabs: [
              Tab(text: 'Photos & Videos'),
              Tab(text: 'Voice Notes'),
              Tab(text: 'Starred'),
            ],
          ),
        ),
        body: AnimatedBuilder(
          animation: deps.chatService,
          builder: (context, _) {
            final msgs = deps.chatService.messagesFor(conversationId);
            final visual = msgs
                .where(
                  (m) =>
                      !m.deletedForEveryone &&
                      !m.viewOnce &&
                      (m.kind == MessageKind.image ||
                          m.kind == MessageKind.video),
                )
                .toList();
            final voices = msgs
                .where(
                  (m) => !m.deletedForEveryone && m.kind == MessageKind.voice,
                )
                .toList();
            final starred = msgs.where((m) => m.starred).toList();

            return TabBarView(
              children: [
                visual.isEmpty
                    ? const Center(child: Text('No shared photos or videos yet'))
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: visual.length,
                        itemBuilder: (_, i) {
                          final m = visual[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MediaViewerScreen(message: m),
                              ),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.purplePrimary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    m.kind == MessageKind.video
                                        ? Icons.videocam_rounded
                                        : Icons.photo_rounded,
                                    color: AppColors.white,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('dd/MM').format(m.createdAt),
                                    style: const TextStyle(
                                      color: AppColors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                voices.isEmpty
                    ? const Center(child: Text('No voice notes in this chat'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: voices.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (_, i) {
                          final m = voices[i];
                          return ListTile(
                            title: VoiceNotePlayer(
                              message: m,
                              isMine: m.senderId == meId,
                            ),
                            subtitle: Text(
                              DateFormat('dd MMM, HH:mm').format(m.createdAt),
                            ),
                          );
                        },
                      ),
                starred.isEmpty
                    ? const Center(child: Text('No starred messages here'))
                    : ListView.separated(
                        itemCount: starred.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final m = starred[i];
                          return ListTile(
                            leading: const Icon(Icons.star_rounded,
                                color: AppColors.purplePrimary),
                            title: Text(m.listPreviewText),
                            subtitle: Text(
                              DateFormat('dd MMM, HH:mm').format(m.createdAt),
                            ),
                          );
                        },
                      ),
              ],
            );
          },
        ),
      ),
    );
  }
}
