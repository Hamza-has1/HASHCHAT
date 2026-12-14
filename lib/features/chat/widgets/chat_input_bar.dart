import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

/// Full WhatsApp-style chat composer:
/// Emoji/Sticker picker toggle, Attachments, Camera, Text, and Voice Notes.
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hasText,
    required this.showPicker,
    required this.onTogglePicker,
    required this.onChanged,
    required this.onSend,
    required this.onOpenAttachments,
    required this.onOpenCamera,
    required this.onVoiceRecorded,
    this.onWebVoiceRecorded,
    this.enterIsSend = false,
    this.isBlocked = false,
    this.isSendingMedia = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasText;
  final bool showPicker;
  final VoidCallback onTogglePicker;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onOpenAttachments;
  final VoidCallback onOpenCamera;
  final Future<void> Function(File audioFile, int durationSeconds)
      onVoiceRecorded;
  final Future<void> Function(int durationSeconds)? onWebVoiceRecorded;
  final bool enterIsSend;
  final bool isBlocked;
  final bool isSendingMedia;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    if (kIsWeb) {
      _recordTimer?.cancel();
      setState(() {
        _recording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
      return;
    }
    try {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Microphone permission required for voice notes')),
          );
        }
        return;
      }

      final dir = await getTemporaryDirectory();
      final outPath =
          '${dir.path}/hc_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: outPath,
      );

      _recordTimer?.cancel();
      setState(() {
        _recording = true;
        _recordSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start recording: $e')),
        );
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    setState(() => _recording = false);
    try {
      await _recorder.cancel();
    } catch (_) {}
  }

  Future<void> _finishRecording() async {
    _recordTimer?.cancel();
    final duration = _recordSeconds.clamp(1, 600);
    setState(() => _recording = false);
    if (kIsWeb) {
      await widget.onWebVoiceRecorded?.call(duration);
      return;
    }
    try {
      await Future<void>.delayed(const Duration(milliseconds: 140));
      final path = await _recorder.stop();
      if (path != null && path.isNotEmpty) {
        final file = File(path);
        if (await file.exists() && await file.length() > 0) {
          await widget.onVoiceRecorded(file, duration);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Empty audio captured. Try speaking louder.')),
          );
        }
      }
    } catch (_) {}
  }

  String _fmtRec(int s) {
    final m = (s ~/ 60).toString();
    final rem = (s % 60).toString().padLeft(2, '0');
    return '$m:$rem';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (widget.isBlocked) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.black : AppColors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkDivider : AppColors.lightDivider,
            ),
          ),
        ),
        child: Text(
          'You blocked this contact. Unblock in Contact Info to send messages.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
      );
    }

    if (_recording) {
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.purplePrimary,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.mic_rounded,
                        color: AppColors.white, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Recording ${_fmtRec(_recordSeconds)}',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _cancelRecording,
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.purplePrimary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _finishRecording,
                child: const Padding(
                  padding: EdgeInsets.all(13),
                  child:
                      Icon(Icons.send_rounded, color: AppColors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final pillColor = isDark
        ? AppColors.darkCard
        : AppColors.white;
    final iconColor = isDark
        ? AppColors.darkTextSecondary
        : AppColors.purplePrimary.withValues(alpha: 0.78);

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      color: Colors.transparent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? AppColors.black : AppColors.purplePrimary)
                        .withValues(alpha: isDark ? 0.34 : 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Emoji & Stickers',
                    onPressed: widget.onTogglePicker,
                    icon: Icon(
                      widget.showPicker
                          ? Icons.keyboard_rounded
                          : Icons.emoji_emotions_outlined,
                      color: widget.showPicker
                          ? AppColors.purplePrimary
                          : iconColor,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: widget.focusNode,
                      onChanged: widget.onChanged,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: widget.enterIsSend
                          ? TextInputAction.send
                          : TextInputAction.newline,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Message...',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                      onSubmitted: (_) {
                        if (widget.hasText) widget.onSend();
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'Attach media & stickers',
                    onPressed: widget.isSendingMedia
                        ? null
                        : widget.onOpenAttachments,
                    icon: Icon(Icons.attach_file_rounded, color: iconColor),
                  ),
                  if (!widget.hasText)
                    IconButton(
                      tooltip: 'Camera',
                      onPressed:
                          widget.isSendingMedia ? null : widget.onOpenCamera,
                      icon:
                          Icon(Icons.camera_alt_outlined, color: iconColor),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Container(
              key: ValueKey(widget.hasText ? 'send_btn' : 'mic_btn'),
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.purpleBright.withValues(alpha: 0.42),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: widget.hasText ? widget.onSend : _startRecording,
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: widget.isSendingMedia
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : Icon(
                            widget.hasText
                                ? Icons.send_rounded
                                : Icons.mic_rounded,
                            color: AppColors.white,
                            size: 22,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
