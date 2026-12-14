import 'package:flutter/material.dart';

/// HashChat Atelier — Ultra-Luxury International Palette:
/// Velvet Obsidian Noir & Warm Alabaster Ivory anchored by Royal Amethyst (#4E1380),
/// Champagne Gold (#D4AF37 / #F3D689), Luminous Violet (#7C3AED), and Sapphire Cyan (#38BDF8).
class AppColors {
  AppColors._();

  // Brand Core & Royal Amethyst Anchor
  static const Color purplePrimary = Color(0xFF4E1380);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  // Luxury Champagne Gold & Platinum Metallics
  static const Color champagneGold = Color(0xFFD4AF37);
  static const Color champagneLight = Color(0xFFF3D689);
  static const Color champagneDeep = Color(0xFF9F7A22);
  static const Color roseGold = Color(0xFFE0B4A4);
  static const Color goldTintLight = Color(0x1AD4AF37);
  static const Color goldTintDark = Color(0x28D4AF37);

  // Evolved Amethyst & Luminous Sapphire Accents
  static const Color purpleDeep = Color(0xFF22083D);
  static const Color purpleBright = Color(0xFF7C3AED);
  static const Color neonViolet = Color(0xFFA855F7);
  static const Color cyberCyan = Color(0xFF38BDF8);
  static const Color cyberBlue = Color(0xFF0284C7);
  static const Color purpleSoft = Color(0xFFD8B4FE);
  static const Color purpleTintLight = Color(0x144E1380);
  static const Color purpleTintDark = Color(0x387C3AED);

  // Day (Light) Mode - Warm Alabaster Silk & Porcelain Ivory
  static const Color lightBackground = Color(0xFFF8F6F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFEFC);
  static const Color lightTextPrimary = Color(0xFF120E1C);
  static const Color lightTextSecondary = Color(0xFF6B657B);
  static const Color lightDivider = Color(0x22B8963A);
  static const Color lightIncomingBubble = Color(0xFFFFFFFF);
  static const Color lightOutgoingBubble = Color(0xFF4E1380);
  static const Color lightChatWallpaper = Color(0xFFF3EFE8);

  // Night (Dark) Mode - Velvet Obsidian Noir & Smoked Onyx
  static const Color darkBackground = Color(0xFF06050A);
  static const Color darkSurface = Color(0xFF100D18);
  static const Color darkCard = Color(0xFF161222);
  static const Color darkTextPrimary = Color(0xFFFAF8F5);
  static const Color darkTextSecondary = Color(0xFFA49DB8);
  static const Color darkDivider = Color(0x33D4AF37);
  static const Color darkIncomingBubble = Color(0xFF181426);
  static const Color darkOutgoingBubble = Color(0xFF5B189A);
  static const Color darkChatWallpaper = Color(0xFF06050A);

  // Status / Blue Read Ticks / Actions
  static const Color tickRead = Color(0xFF38BDF8);
  static const Color tickReadLight = Color(0xFF0284C7);
  static const Color onlineDot = Color(0xFF10B981);
  static const Color danger = Color(0xFFE5484D);

  // Signature Luxury Gradients
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF2E0B52), Color(0xFF4E1380), Color(0xFF7C3AED)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient luxuryGoldGradient = LinearGradient(
    colors: [Color(0xFFF3D689), Color(0xFFD4AF37), Color(0xFFB38728)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient luxuryNoirGradient = LinearGradient(
    colors: [Color(0xFF1E1731), Color(0xFF100D1A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient luxuryIvoryGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF5F0E6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient outgoingBubbleGradient = LinearGradient(
    colors: [Color(0xFF6B21A8), Color(0xFF4E1380), Color(0xFF350C5C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cyberAccentGradient = LinearGradient(
    colors: [Color(0xFFD4AF37), Color(0xFF7C3AED)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<String> avatarPaletteHex = [
    '#4E1380',
    '#000000',
    '#FFFFFF',
  ];

  static String extractHex(String spec) {
    final parts = spec.split('|');
    final first = parts.isEmpty ? '' : parts.first.trim();
    return first.isEmpty ? '#4E1380' : first;
  }

  static String? extractBase64(String spec) {
    for (final part in spec.split('|')) {
      if (part.startsWith('B64:')) {
        final b64 = part.substring(4).trim();
        return b64.isEmpty ? null : b64;
      }
    }
    return null;
  }

  static String? extractStatusesPayload(String spec) {
    for (final part in spec.split('|')) {
      if (part.startsWith('ST:')) {
        final payload = part.substring(3).trim();
        return payload.isEmpty ? null : payload;
      }
    }
    return null;
  }

  static String? extractAdminPayload(String spec) {
    for (final part in spec.split('|')) {
      if (part.startsWith('ADM:')) {
        final payload = part.substring(4).trim();
        return payload.isEmpty ? null : payload;
      }
    }
    return null;
  }

  static String composeAvatarSpec({
    required String hex,
    String? dpBase64,
    String? statusesPayload,
    String? adminPayload,
  }) {
    final cleanHex = extractHex(hex);
    final segments = <String>[cleanHex];
    if (dpBase64 != null && dpBase64.trim().isNotEmpty) {
      segments.add('B64:${dpBase64.trim()}');
    }
    if (statusesPayload != null && statusesPayload.trim().isNotEmpty) {
      segments.add('ST:${statusesPayload.trim()}');
    }
    if (adminPayload != null && adminPayload.trim().isNotEmpty) {
      segments.add('ADM:${adminPayload.trim()}');
    }
    return segments.join('|');
  }

  static Color fromHex(String hex) {
    final cleaned = extractHex(hex).replaceAll('#', '').trim().toUpperCase();
    return switch (cleaned) {
      '000000' => black,
      'FFFFFF' => white,
      _ => purplePrimary,
    };
  }
}
