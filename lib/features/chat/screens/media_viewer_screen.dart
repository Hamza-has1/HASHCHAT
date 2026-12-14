import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';

class MediaViewerScreen extends StatefulWidget {
  const MediaViewerScreen({
    super.key,
    required this.message,
    this.onViewedConsume,
  });

  final MessageModel message;
  final Future<void> Function()? onViewedConsume;

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  File? _file;
  bool _loading = true;
  bool _consumed = false;
  VideoPlayerController? _videoCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMedia());
  }

  Future<void> _loadMedia() async {
    final mediaSvc = AppScope.of(context).mediaService;
    final isVideo = widget.message.kind == MessageKind.video;
    final f = await mediaSvc.materializeFile(
      cacheKey: widget.message.clientMsgId,
      ext: isVideo ? 'mp4' : 'jpg',
      storagePath: widget.message.storagePath,
      mediaUrl: widget.message.mediaUrl,
      inlineBase64: widget.message.inlineBase64,
    );
    if (!mounted) return;
    if (f != null && isVideo) {
      try {
        final ctrl = VideoPlayerController.file(f);
        await ctrl.initialize();
        await ctrl.setLooping(true);
        await ctrl.play();
        if (mounted) _videoCtrl = ctrl;
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _file = f;
        _loading = false;
      });
    }
  }

  Future<void> _handleExit() async {
    if (!_consumed &&
        _file != null &&
        widget.message.viewOnce &&
        widget.onViewedConsume != null) {
      _consumed = true;
      await widget.onViewedConsume!();
    }
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    if (!_consumed &&
        _file != null &&
        widget.message.viewOnce &&
        widget.onViewedConsume != null) {
      _consumed = true;
      widget.onViewedConsume!();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = widget.message.kind == MessageKind.video;
    return PopScope(
      onPopInvokedWithResult: (_, _) => _handleExit(),
      child: Scaffold(
        backgroundColor: AppColors.black,
        appBar: AppBar(
          backgroundColor: AppColors.black,
          foregroundColor: AppColors.white,
          title: Text(
            widget.message.viewOnce
                ? 'View-Once ${isVideo ? 'Video' : 'Photo'}'
                : (isVideo ? 'Video' : 'Photo'),
          ),
        ),
        body: Column(
          children: [
            if (widget.message.viewOnce)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: AppColors.purplePrimary,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.looks_one_rounded,
                        size: 16, color: AppColors.white),
                    SizedBox(width: 8),
                    Text(
                      'This media auto-deletes right after you close it.',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: Center(
                child: _loading
                    ? const CircularProgressIndicator(color: AppColors.white)
                    : _file == null
                        ? Text(
                            'Media unavailable or expired',
                            style: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.7),
                            ),
                          )
                        : isVideo
                            ? (_videoCtrl?.value.isInitialized ?? false)
                                ? GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        if (_videoCtrl!.value.isPlaying) {
                                          _videoCtrl!.pause();
                                        } else {
                                          _videoCtrl!.play();
                                        }
                                      });
                                    },
                                    child: AspectRatio(
                                      aspectRatio:
                                          _videoCtrl!.value.aspectRatio,
                                      child: VideoPlayer(_videoCtrl!),
                                    ),
                                  )
                                : const CircularProgressIndicator(
                                    color: AppColors.white,
                                  )
                            : InteractiveViewer(
                                child: Image.file(_file!, fit: BoxFit.contain),
                              ),
              ),
            ),
            if (isVideo && _videoCtrl != null && _videoCtrl!.value.isInitialized)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.purplePrimary,
                          foregroundColor: AppColors.white,
                        ),
                        onPressed: () {
                          setState(() {
                            if (_videoCtrl!.value.isPlaying) {
                              _videoCtrl!.pause();
                            } else {
                              _videoCtrl!.play();
                            }
                          });
                        },
                        icon: Icon(
                          _videoCtrl!.value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.message.text.isNotEmpty)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    widget.message.text,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: AppColors.white, fontSize: 15),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
