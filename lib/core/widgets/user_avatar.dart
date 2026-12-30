import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/theme/app_theme.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.displayName,
    required this.colorHex,
    this.radius = 22,
    this.showOnlineDot = false,
    this.isOnline = false,
    this.gildedRing = false,
  });

  final String displayName;
  final String colorHex;
  final double radius;
  final bool showOnlineDot;
  final bool isOnline;
  final bool gildedRing;

  static final Map<String, Uint8List> _decodedCache = {};

  static Uint8List? _decodePhoto(String spec) {
    final b64 = AppColors.extractBase64(spec);
    if (b64 == null) return null;
    final cached = _decodedCache[b64];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(b64);
      if (_decodedCache.length > 64) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[b64] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  String get _initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppColors.fromHex(colorHex);
    final photoBytes = _decodePhoto(colorHex);
    final isWhiteBg = bg == AppColors.white;

    final avatarCore = CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      backgroundImage: photoBytes != null ? MemoryImage(photoBytes) : null,
      child: photoBytes != null
          ? null
          : Text(
              _initials,
              style: TextStyle(
                fontFamily: AppTheme.displayFont,
                color: isWhiteBg ? AppColors.purplePrimary : AppColors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                fontSize: radius * 0.72,
              ),
            ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: gildedRing ? const EdgeInsets.all(2.2) : EdgeInsets.zero,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: gildedRing ? AppColors.heroGradient : null,
            boxShadow: [
              BoxShadow(
                color: (gildedRing ? AppColors.purpleBright : AppColors.black)
                    .withValues(alpha: gildedRing ? 0.28 : 0.12),
                blurRadius: gildedRing ? 12 : 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: gildedRing
              ? Container(
                  padding: const EdgeInsets.all(1.8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: avatarCore,
                )
              : avatarCore,
        ),
        if (showOnlineDot && isOnline)
          Positioned(
            right: -1,
            bottom: -1,
            child: PulseOnlineDot(
              size: radius * 0.54,
              borderColor: Theme.of(context).scaffoldBackgroundColor,
            ),
          ),
      ],
    );
  }
}
