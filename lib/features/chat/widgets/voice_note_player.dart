import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';

class VoiceNotePlayer extends StatefulWidget {
  const VoiceNotePlayer({
    super.key,
    required this.message,
    required this.isMine,
  });

  final MessageModel message;
  final bool isMine;

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;

  bool _playing = false;
  bool _loading = false;
  Duration _position = Duration.zero;
  late final Duration _total =
      Duration(seconds: widget.message.durationSeconds.clamp(1, 3600));

  @override
  void initState() {
    super.initState();
    _stateSub = _player.onPlayerStateChanged.listen((s) {
      if (!mounted) return;
      setState(() {
        _playing = s == PlayerState.playing;
        if (s == PlayerState.completed) {
          _playing = false;
          _position = Duration.zero;
        }
      });
    });
    _posSub = _player.onPositionChanged.listen((p) {
      if (mounted) setState(() => _position = p);
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
      return;
    }
    final mediaSvc = AppScope.of(context).mediaService;
    setState(() => _loading = true);
    try {
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setVolume(1.0);
      final inline = widget.message.inlineBase64;
      if (inline != null && inline.isNotEmpty) {
        await _player.play(BytesSource(base64Decode(inline)));
        return;
      }
      final f = await mediaSvc.materializeFile(
        cacheKey: widget.message.clientMsgId,
        ext: 'm4a',
        storagePath: widget.message.storagePath,
        mediaUrl: widget.message.mediaUrl,
        inlineBase64: widget.message.inlineBase64,
      );
      if (f != null) {
        await _player.play(DeviceFileSource(f.path));
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _fmt(Duration d) {
    final m = (d.inSeconds ~/ 60).toString();
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = widget.isMine
        ? AppColors.white
        : (isDark ? AppColors.white : AppColors.black);
    final accent = widget.isMine ? AppColors.white : AppColors.purplePrimary;
    final progress = (_position.inMilliseconds /
            (_total.inMilliseconds > 0 ? _total.inMilliseconds : 1000))
        .clamp(0.0, 1.0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          customBorder: const CircleBorder(),
          onTap: _loading ? null : _toggle,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: widget.isMine ? 0.22 : 0.14),
              shape: BoxShape.circle,
            ),
            child: _loading
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fg,
                    ),
                  )
                : Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: widget.isMine ? AppColors.white : AppColors.purplePrimary,
                    size: 24,
                  ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 152,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _playing ? progress : 0,
                  minHeight: 5,
                  backgroundColor: fg.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _playing
                    ? '${_fmt(_position)} / ${_fmt(_total)}'
                    : '${_fmt(_total)} · Voice note',
                style: TextStyle(
                  fontSize: 11,
                  color: fg.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
