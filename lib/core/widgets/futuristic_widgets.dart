import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/theme/app_theme.dart';

/// Borderless minimalist luxury ambient backdrop with soft radial lighting.
class FuturisticAmbientBackground extends StatelessWidget {
  const FuturisticAmbientBackground({
    super.key,
    required this.child,
    this.baseColor,
    this.intensity = 1.0,
  });

  final Widget child;
  final Color? baseColor;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = baseColor ??
        (isDark ? AppColors.darkBackground : AppColors.lightBackground);
    final amethystAlpha = (isDark ? 0.18 : 0.055) * intensity;
    final mistAlpha = (isDark ? 0.09 : 0.045) * intensity;

    return ColoredBox(
      color: bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -140,
            left: -110,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.purpleBright.withValues(alpha: amethystAlpha),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            right: -100,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.cyberCyan.withValues(alpha: mistAlpha),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Pure borderless optical frosted glass surface with soft specular sheen
/// and multi-layered ambient depth (no harsh outline).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 26,
    this.padding,
    this.margin,
    this.blurSigma = 22,
    this.gilded = false,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double blurSigma;
  final bool gilded;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topColor = isDark
        ? AppColors.darkCard.withValues(alpha: 0.88)
        : AppColors.white.withValues(alpha: 0.94);
    final bottomColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.80)
        : AppColors.lightCard.withValues(alpha: 0.86);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.black : AppColors.purplePrimary)
                .withValues(alpha: isDark ? 0.44 : 0.08),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: AppColors.black.withValues(alpha: isDark ? 0.24 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topColor, bottomColor],
              ),
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Pure borderless elevated card with subtle desktop hover micro-lift,
/// wrapped in Material so ListTile ink splashes always render cleanly.
class LuxuryCard extends StatefulWidget {
  const LuxuryCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
    this.borderRadius = 22,
    this.gilded = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool gilded;
  final VoidCallback? onTap;

  @override
  State<LuxuryCard> createState() => _LuxuryCardState();
}

class _LuxuryCardState extends State<LuxuryCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? AppColors.darkCard : AppColors.lightCard;
    final interactive = widget.onTap != null;

    final content = widget.padding != null
        ? Padding(padding: widget.padding!, child: widget.child)
        : widget.child;

    return MouseRegion(
      onEnter: interactive ? (_) => setState(() => _hovered = true) : null,
      onExit: interactive ? (_) => setState(() => _hovered = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        margin: widget.margin,
        transform: Matrix4.translationValues(0, _hovered ? -1.5 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: [
            BoxShadow(
              color: (isDark ? AppColors.black : AppColors.purplePrimary)
                  .withValues(
                alpha: _hovered
                    ? (isDark ? 0.44 : 0.10)
                    : (isDark ? 0.32 : 0.055),
              ),
              blurRadius: _hovered ? 26 : (widget.gilded ? 22 : 16),
              offset: Offset(0, _hovered ? 10 : 6),
            ),
          ],
        ),
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: widget.onTap != null
              ? InkWell(onTap: widget.onTap, child: content)
              : content,
        ),
      ),
    );
  }
}

/// 60fps accessible staggered entrance animation (respects reduced motion,
/// uses easeOutExpo, and is 100% pumpAndSettle-safe).
class LuxuryEntrance extends StatelessWidget {
  const LuxuryEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 10,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final totalMs = 300 + delayMs.clamp(0, 220);
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: totalMs),
      curve: Curves.easeOutExpo,
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (_, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, offsetY * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Borderless tactile luxury button with hover elevation, press-scale physics
/// (0.975), and smooth ambient glow.
class LuxuryButton extends StatefulWidget {
  const LuxuryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gold = false,
    this.outlined = false,
    this.loading = false,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool gold;
  final bool outlined;
  final bool loading;
  final double height;

  @override
  State<LuxuryButton> createState() => _LuxuryButtonState();
}

class _LuxuryButtonState extends State<LuxuryButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onPressed != null && !widget.loading;

    final BoxDecoration decoration;
    final Color fgColor;

    if (widget.outlined) {
      fgColor = isDark ? AppColors.darkTextPrimary : AppColors.purplePrimary;
      decoration = BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.black : AppColors.purplePrimary)
                .withValues(
              alpha: _hovered
                  ? (isDark ? 0.38 : 0.11)
                  : (isDark ? 0.28 : 0.065),
            ),
            blurRadius: _hovered ? 22 : 16,
            offset: Offset(0, _hovered ? 8 : 5),
          ),
        ],
      );
    } else if (widget.gold) {
      fgColor = isDark ? AppColors.darkBackground : AppColors.white;
      decoration = BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFEAE5F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFF181426), Color(0xFF2D2345)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(
              alpha: _hovered ? (isDark ? 0.36 : 0.24) : (isDark ? 0.26 : 0.16),
            ),
            blurRadius: _hovered ? 22 : 16,
            offset: Offset(0, _hovered ? 9 : 7),
          ),
        ],
      );
    } else {
      fgColor = AppColors.white;
      decoration = BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.purplePrimary
                .withValues(alpha: _hovered ? 0.46 : 0.34),
            blurRadius: _hovered ? 26 : 18,
            offset: Offset(0, _hovered ? 10 : 7),
          ),
        ],
      );
    }

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
      onExit: enabled ? (_) => setState(() => _hovered = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : (_hovered ? 1.008 : 1.0),
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.55,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            height: widget.height,
            decoration: decoration,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: enabled ? widget.onPressed : null,
                onHighlightChanged: (v) {
                  if (mounted) setState(() => _pressed = v);
                },
                child: Center(
                  child: widget.loading
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.3,
                            color: fgColor,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.icon != null) ...[
                              Icon(widget.icon, size: 19, color: fgColor),
                              const SizedBox(width: 9),
                            ],
                            Flexible(
                              child: Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTheme.bodyFont,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.1,
                                  color: fgColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Editorial tracked section title — clean, borderless minimalism.
class LuxurySectionLabel extends StatelessWidget {
  const LuxurySectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 8),
  });

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
          color: isDark
              ? AppColors.darkTextSecondary
              : AppColors.lightTextSecondary,
        ),
      ),
    );
  }
}

/// Borderless soft-tinted squircle icon badge.
class LuxuryIconBadge extends StatelessWidget {
  const LuxuryIconBadge({
    super.key,
    required this.icon,
    this.size = 40,
    this.iconSize = 20,
    this.gold = false,
    this.danger = false,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final bool gold;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bg;
    final Color fg;

    if (danger) {
      bg = AppColors.danger.withValues(alpha: isDark ? 0.18 : 0.10);
      fg = AppColors.danger;
    } else if (gold) {
      bg = AppColors.purpleBright.withValues(alpha: isDark ? 0.24 : 0.12);
      fg = isDark ? AppColors.purpleSoft : AppColors.purplePrimary;
    } else {
      bg = isDark
          ? AppColors.white.withValues(alpha: 0.07)
          : AppColors.purplePrimary.withValues(alpha: 0.07);
      fg = isDark ? AppColors.darkTextPrimary : AppColors.purplePrimary;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }
}

/// Borderless minimalist pill badge (e.g. "ATELIER", "PRO", "VERIFIED").
class LuxuryGoldBadge extends StatelessWidget {
  const LuxuryGoldBadge({
    super.key,
    required this.label,
    this.icon,
  });

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.white.withValues(alpha: 0.09)
            : AppColors.purplePrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 12,
              color: isDark ? AppColors.purpleSoft : AppColors.purplePrimary,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: isDark ? AppColors.darkTextPrimary : AppColors.purplePrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Glowing online status indicator dot with smooth entrance pulse (test-safe).
class PulseOnlineDot extends StatelessWidget {
  const PulseOnlineDot({
    super.key,
    required this.size,
    required this.borderColor,
  });

  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.onlineDot,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.onlineDot.withValues(alpha: 0.55),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return dot;
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.5, end: 1.0),
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: dot,
    );
  }
}
