import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class MediaPreviewResult {
  const MediaPreviewResult({
    required this.caption,
    required this.viewOnce,
  });

  final String caption;
  final bool viewOnce;
}

class MediaPreviewScreen extends StatefulWidget {
  const MediaPreviewScreen({
    super.key,
    required this.file,
    required this.isVideo,
  });

  final File file;
  final bool isVideo;

  @override
  State<MediaPreviewScreen> createState() => _MediaPreviewScreenState();
}

class _MediaPreviewScreenState extends State<MediaPreviewScreen> {
  final _captionCtrl = TextEditingController();
  bool _viewOnce = false;
  VideoPlayerController? _videoCtrl;

  @override
  void initState() {
    super.initState();
    _viewOnce = !widget.isVideo;
    if (widget.isVideo && !kIsWeb) {
      _videoCtrl = VideoPlayerController.file(widget.file)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
            _videoCtrl?.setLooping(true);
            _videoCtrl?.play();
          }
        });
    }
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    _captionCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.white,
        title: Text(widget.isVideo ? 'Send Video' : 'Send View-Once Photo'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: !widget.isVideo
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppColors.heroGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.looks_one_rounded,
                          size: 16,
                          color: AppColors.white,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'View Once Only',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                : TextButton.icon(
                    onPressed: () => setState(() => _viewOnce = !_viewOnce),
                    style: TextButton.styleFrom(
                      backgroundColor: _viewOnce
                          ? AppColors.purplePrimary
                          : AppColors.white.withValues(alpha: 0.14),
                      foregroundColor: AppColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: Icon(
                      _viewOnce
                          ? Icons.looks_one_rounded
                          : Icons.looks_one_outlined,
                      size: 18,
                    ),
                    label: Text(
                      _viewOnce ? 'View Once ON' : 'View Once',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: widget.isVideo
                  ? (_videoCtrl?.value.isInitialized ?? false)
                      ? AspectRatio(
                          aspectRatio: _videoCtrl!.value.aspectRatio,
                          child: VideoPlayer(_videoCtrl!),
                        )
                      : const CircularProgressIndicator(
                          color: AppColors.white,
                        )
                  : (kIsWeb
                      ? const Icon(
                          Icons.photo_rounded,
                          size: 80,
                          color: AppColors.white,
                        )
                      : InteractiveViewer(
                          child: Image.file(widget.file, fit: BoxFit.contain),
                        )),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _captionCtrl,
                      style: const TextStyle(color: AppColors.white),
                      decoration: InputDecoration(
                        hintText: _viewOnce
                            ? 'View-once media auto-deletes after viewing'
                            : 'Add a caption...',
                        hintStyle: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.6),
                        ),
                        filled: true,
                        fillColor: AppColors.white.withValues(alpha: 0.12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FloatingActionButton(
                    onPressed: () {
                      Navigator.of(context).pop(
                        MediaPreviewResult(
                          caption: _captionCtrl.text.trim(),
                          viewOnce: !widget.isVideo ? true : _viewOnce,
                        ),
                      );
                    },
                    backgroundColor: AppColors.purplePrimary,
                    foregroundColor: AppColors.white,
                    child: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
