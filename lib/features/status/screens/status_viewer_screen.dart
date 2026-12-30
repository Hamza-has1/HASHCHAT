import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/user_avatar.dart';
import 'package:hashchat_supabase/features/status/models/status_model.dart';

class StatusViewerScreen extends StatefulWidget {
  const StatusViewerScreen({
    super.key,
    required this.statuses,
    this.initialIndex = 0,
  });

  final List<StatusModel> statuses;
  final int initialIndex;

  @override
  State<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends State<StatusViewerScreen> {
  late int _index;
  VideoPlayerController? _videoCtrl;
  Uint8List? _imageBytes;
  bool _loadingMedia = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.statuses.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCurrent());
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    super.dispose();
  }

  Future<void> _loadCurrent() async {
    _videoCtrl?.dispose();
    _videoCtrl = null;
    _imageBytes = null;

    if (!mounted || widget.statuses.isEmpty) return;
    final current = widget.statuses[_index];
    final deps = AppScope.of(context);
    deps.statusService.markViewed(current);

    if (current.mediaKind == StatusMediaKind.text) {
      setState(() => _loadingMedia = false);
      return;
    }

    setState(() => _loadingMedia = true);
    try {
      final bytes = await deps.statusService.loadStatusBytes(current);
      if (!mounted) return;
      if (current.mediaKind == StatusMediaKind.image) {
        _imageBytes = bytes;
      } else if (current.mediaKind == StatusMediaKind.video &&
          bytes != null &&
          !kIsWeb) {
        final dir = await getTemporaryDirectory();
        final tmp = File('${dir.path}/hc_status_${current.id}.mp4');
        await tmp.writeAsBytes(bytes, flush: true);
        final ctrl = VideoPlayerController.file(tmp);
        await ctrl.initialize();
        await ctrl.setLooping(true);
        await ctrl.play();
        if (mounted) _videoCtrl = ctrl;
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingMedia = false);
    }
  }

  void _next() {
    if (_index + 1 < widget.statuses.length) {
      setState(() => _index++);
      _loadCurrent();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _prev() {
    if (_index > 0) {
      setState(() => _index--);
      _loadCurrent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    return AnimatedBuilder(
      animation: Listenable.merge([deps.statusService, deps.chatService]),
      builder: (context, _) {
        final rawCurrent = widget.statuses[_index];
        final current = deps.statusService.activeStatuses.firstWhere(
          (s) => s.id == rawCurrent.id,
          orElse: () => rawCurrent,
        );
        final me = deps.authService.currentUser;
        final myId = me?.id ?? '';
        final isMine = current.userId == myId;
        final livePeer =
            isMine ? null : deps.chatService.peerForUid(current.userId);
        final ownerName = isMine
            ? (me?.displayName ?? current.ownerName)
            : (livePeer?.displayName ?? current.ownerName);
        final ownerColor = isMine
            ? (me?.avatarColor ?? current.ownerColorHex)
            : (livePeer?.avatarColor ?? current.ownerColorHex);
        final bg = current.mediaKind == StatusMediaKind.text
            ? AppColors.fromHex(current.backgroundHex)
            : AppColors.black;
        final fg = bg == AppColors.white ? AppColors.black : AppColors.white;

        return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: GestureDetector(
          onTapUp: (details) {
            final w = MediaQuery.of(context).size.width;
            if (details.globalPosition.dx < w * 0.32) {
              _prev();
            } else {
              _next();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (current.mediaKind == StatusMediaKind.text)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      current.caption,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: fg,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                )
              else if (_loadingMedia)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.white),
                )
              else if (current.mediaKind == StatusMediaKind.image &&
                  _imageBytes != null)
                Center(child: Image.memory(_imageBytes!, fit: BoxFit.contain))
              else if (_videoCtrl != null && _videoCtrl!.value.isInitialized)
                Center(
                  child: AspectRatio(
                    aspectRatio: _videoCtrl!.value.aspectRatio,
                    child: VideoPlayer(_videoCtrl!),
                  ),
                )
              else
                const Center(
                  child: Text(
                    'Media preview unavailable',
                    style: TextStyle(color: AppColors.white),
                  ),
                ),

              // Top progress bars & header
              Positioned(
                top: 8,
                left: 12,
                right: 12,
                child: Column(
                  children: [
                    Row(
                      children: List.generate(widget.statuses.length, (i) {
                        return Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: i <= _index
                                  ? (bg == AppColors.white
                                      ? AppColors.purplePrimary
                                      : AppColors.white)
                                  : AppColors.purpleTintDark,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(Icons.arrow_back_rounded, color: fg),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        UserAvatar(
                          displayName: ownerName,
                          colorHex: ownerColor,
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ownerName,
                                style: TextStyle(
                                  color: fg,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '${DateFormat('HH:mm').format(current.createdAt.toLocal())} · ${current.remainingLabel}',
                                style: TextStyle(
                                  color: fg.withValues(alpha: 0.78),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isMine)
                          IconButton(
                            tooltip: 'Delete status',
                            icon: Icon(Icons.delete_outline_rounded, color: fg),
                            onPressed: () async {
                              await AppScope.of(context)
                                  .statusService
                                  .deleteStatus(current);
                              if (!context.mounted) return;
                              Navigator.of(context).pop();
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              if (current.mediaKind != StatusMediaKind.text &&
                  current.caption.isNotEmpty)
                Positioned(
                  bottom: 84,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      current.caption,
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: AppColors.white, fontSize: 14),
                    ),
                  ),
                ),

              if (isMine)
                Positioned(
                  bottom: 20,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.black.withValues(alpha: 0.56),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.remove_red_eye_rounded,
                            color: AppColors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${current.viewerCount} view${current.viewerCount == 1 ? '' : 's'}',
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (current.reactions.isNotEmpty) ...[
                            const SizedBox(width: 12),
                            Text(
                              current.reactions.values.take(6).join(' '),
                              style: const TextStyle(fontSize: 15),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${current.reactions.length}',
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

              if (!isMine)
                Positioned(
                  bottom: 18,
                  left: 16,
                  right: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: const ['💜', '🔥', '✨', '👏', '😍'].map((emoji) {
                      final selected = current.reactions[myId] == emoji;
                      return InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () async {
                          await deps.statusService.reactToStatus(current, emoji);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                selected
                                    ? 'Removed reaction'
                                    : 'Reacted $emoji to $ownerName\'s status',
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.purplePrimary
                                : AppColors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            emoji,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
        );
      },
    );
  }
}
