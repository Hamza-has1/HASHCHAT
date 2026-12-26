import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';

/// WhatsApp-style interactive voice note player with deterministic waveform
/// bars, tap-to-seek scrubbing, and streaming/cache fallback.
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
  StreamSubscription<Duration>? _durSub;

  bool _playing = false;
  bool _loading = false;
  Duration _position = Duration.zero;
  late Duration _total =
      Duration(seconds: widget.message.durationSeconds.clamp(1, 3600));

  late final List<double> _waveformBars = _buildWaveform(
    widget.message.clientMsgId,
    count: 24,
  );

  static List<double> _buildWaveform(String seed, {required int count}) {
    var h = seed.hashCode & 0x7FFFFFFF;
    return List<double>.generate(count, (i) {
      h = (h * 1103515245 + 12345) & 0x7FFFFFFF;
      final r = (h % 100) / 100.0;
      return 0.25 + 0.75 * r;
    });
  }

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
    _durSub = _player.onDurationChanged.listen((d) {
      if (mounted && d.inMilliseconds > 0) {
        setState(() => _total = d);
      }
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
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
      final url = widget.message.mediaUrl;
      if (url != null && url.isNotEmpty) {
        await _player.play(UrlSource(url));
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

  Future<void> _seekToFraction(double fraction) async {
    final targetMs = (_total.inMilliseconds * fraction.clamp(0.0, 1.0)).round();
    final target = Duration(milliseconds: targetMs);
    setState(() => _position = target);
    try {
      await _player.seek(target);
    } catch (_) {}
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
                    color: widget.isMine
                        ? AppColors.white
                        : AppColors.purplePrimary,
                    size: 24,
                  ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 158,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              LayoutBuilder(
                builder: (_, constraints) {
                  final width = constraints.maxWidth;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) {
                      if (width > 0) {
                        _seekToFraction(d.localPosition.dx / width);
                      }
                    },
                    child: SizedBox(
                      height: 24,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: List.generate(_waveformBars.length, (i) {
                          final barPos = (i + 0.5) / _waveformBars.length;
                          final filled = barPos <= progress;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 100),
                            width: 3,
                            height: 6 + _waveformBars[i] * 16,
                            decoration: BoxDecoration(
                              color: filled
                                  ? accent
                                  : fg.withValues(alpha: 0.26),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        }),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 3),
              Text(
                _playing || _position > Duration.zero
                    ? '${_fmt(_position)} / ${_fmt(_total)}'
                    : '${_fmt(_total)} · Voice note',
                style: TextStyle(
                  fontSize: 10.5,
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
