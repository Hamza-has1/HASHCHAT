import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/status/models/status_model.dart';

/// Full-screen WhatsApp-style 24-hour Status Composer for HashChat
class StatusComposerScreen extends StatefulWidget {
  const StatusComposerScreen({
    super.key,
    this.initialKind = StatusMediaKind.text,
    this.autoPickSource,
    this.autoPickVideo = false,
  });

  final StatusMediaKind initialKind;
  final ImageSource? autoPickSource;
  final bool autoPickVideo;

  @override
  State<StatusComposerScreen> createState() => _StatusComposerScreenState();
}

class _StatusComposerScreenState extends State<StatusComposerScreen> {
  final _captionCtrl = TextEditingController();
  final _picker = ImagePicker();

  late StatusMediaKind _kind;
  File? _mediaFile;
  int _colorIndex = 0;
  static const List<String> _statusColors = [
    '#4E1380',
    '#000000',
    '#FFFFFF',
  ];

  String get _bgHex => _statusColors[_colorIndex % _statusColors.length];
  final String _privacy = 'everyone';
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    if (widget.autoPickSource != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pickMedia(
          source: widget.autoPickSource!,
          isVideo: widget.autoPickVideo,
        );
      });
    }
  }

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  void _cycleColor() {
    setState(() {
      _colorIndex = (_colorIndex + 1) % _statusColors.length;
    });
  }

  Future<void> _pickMedia({
    required ImageSource source,
    required bool isVideo,
  }) async {
    if (kIsWeb) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Text status works on Web; camera/gallery is for mobile.'),
          ),
        );
      }
      return;
    }
    if (source == ImageSource.camera) {
      await Permission.camera.request();
      if (isVideo) await Permission.microphone.request();
    } else {
      await Permission.photos.request();
      if (isVideo) await Permission.videos.request();
    }

    final XFile? picked = isVideo
        ? await _picker.pickVideo(
            source: source,
            maxDuration: const Duration(seconds: 45),
          )
        : await _picker.pickImage(
            source: source,
            imageQuality: 82,
            maxWidth: 1440,
          );

    if (picked == null || !mounted) return;
    setState(() {
      _mediaFile = File(picked.path);
      _kind = isVideo ? StatusMediaKind.video : StatusMediaKind.image;
    });
  }

  Future<void> _publish() async {
    final deps = AppScope.of(context);
    if (!deps.settingsService.settings.allowStatuses) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Status updates are currently unavailable by Admin.'),
          backgroundColor: AppColors.purplePrimary,
        ),
      );
      return;
    }

    if (_kind == StatusMediaKind.text && _captionCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Type a status message first')),
      );
      return;
    }
    if (_kind != StatusMediaKind.text && _mediaFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a photo or video first')),
      );
      return;
    }

    setState(() => _posting = true);
    try {
      await deps.statusService.postStatus(
        kind: _kind,
        caption: _captionCtrl.text.trim(),
        mediaFile: _mediaFile,
        backgroundHex: _bgHex,
        privacyMode: _privacy,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not publish status: $e')),
      );
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTextMode = _kind == StatusMediaKind.text || _mediaFile == null;
    final bgColor = isTextMode ? AppColors.fromHex(_bgHex) : AppColors.black;
    final fgColor = isTextMode
        ? (bgColor == AppColors.white ? AppColors.black : AppColors.white)
        : AppColors.white;

    return PopScope(
      canPop: !_posting,
      child: Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Content Body: Centered text or full-screen media
              if (isTextMode)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: TextField(
                      controller: _captionCtrl,
                      autofocus: true,
                      maxLines: null,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: fgColor,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                      cursorColor: fgColor,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        hintText: 'Type a status...',
                        hintStyle: TextStyle(
                          color: fgColor.withValues(alpha: 0.5),
                          fontSize: 26,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Positioned.fill(
                  child: _kind == StatusMediaKind.image
                      ? Image.file(_mediaFile!, fit: BoxFit.contain)
                      : Container(
                          color: AppColors.black,
                          child: const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: AppColors.white,
                                  size: 72,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Video status ready',
                                  style: TextStyle(
                                    color: AppColors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),

              // Top Controls Header
              Positioned(
                top: 8,
                left: 12,
                right: 12,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close',
                      icon: Icon(Icons.close_rounded, color: fgColor, size: 28),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (isTextMode)
                      IconButton(
                        tooltip: 'Change Background Color',
                        icon: Icon(Icons.palette_rounded, color: fgColor, size: 24),
                        onPressed: _cycleColor,
                      ),
                    IconButton(
                      tooltip: 'Camera',
                      icon: Icon(Icons.photo_camera_rounded, color: fgColor, size: 24),
                      onPressed: () =>
                          _pickMedia(source: ImageSource.camera, isVideo: false),
                    ),
                    IconButton(
                      tooltip: 'Gallery',
                      icon: Icon(Icons.photo_library_rounded, color: fgColor, size: 24),
                      onPressed: () =>
                          _pickMedia(source: ImageSource.gallery, isVideo: false),
                    ),
                    if (!isTextMode)
                      IconButton(
                        tooltip: 'Switch to Text',
                        icon: Icon(Icons.text_fields_rounded, color: fgColor, size: 24),
                        onPressed: () => setState(() {
                          _mediaFile = null;
                          _kind = StatusMediaKind.text;
                        }),
                      ),
                  ],
                ),
              ),

              // Bottom Caption & Send Bar
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isTextMode)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.black.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: AppColors.white.withValues(alpha: 0.3)),
                        ),
                        child: TextField(
                          controller: _captionCtrl,
                          style: const TextStyle(color: AppColors.white, fontSize: 15),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Add a caption...',
                            hintStyle: TextStyle(
                              color: AppColors.white.withValues(alpha: 0.6),
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        // Privacy indicator badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isTextMode
                                ? (bgColor == AppColors.white
                                    ? AppColors.black.withValues(alpha: 0.08)
                                    : AppColors.white.withValues(alpha: 0.16))
                                : AppColors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.timelapse_rounded,
                                size: 14,
                                color: fgColor.withValues(alpha: 0.85),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '24 Hours Auto-Expire',
                                style: TextStyle(
                                  color: fgColor.withValues(alpha: 0.9),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Floating Send Button
                        InkWell(
                          onTap: _posting ? null : _publish,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: AppColors.purplePrimary,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.purplePrimary.withValues(alpha: 0.4),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: _posting
                                ? const Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.white,
                                      ),
                                    ),
                                  )
                                : const Icon(
                                    Icons.send_rounded,
                                    color: AppColors.white,
                                    size: 24,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
