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
    final amethystAlpha = (isDark ? 0.20 : 0.06) * intensity;
    final mistAlpha = (isDark ? 0.10 : 0.05) * intensity;

    return ColoredBox(
      color: bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -130,
            left: -100,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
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
          Positioned(
            bottom: -140,
            right: -90,
            child: IgnorePointer(
              child: Container(
                width: 320,
                height: 320,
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
          child,
        ],
      ),
    );
  }
}

/// Pure borderless frosted glass surface with soft ambient elevation.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding,
    this.margin,
    this.blurSigma = 20,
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
    final surface = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.86)
        : AppColors.white.withValues(alpha: 0.92);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.black : AppColors.purplePrimary)
                .withValues(alpha: isDark ? 0.42 : 0.08),
            blurRadius: 26,
            offset: const Offset(0, 10),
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
              color: surface,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Pure borderless elevated card wrapped in Material so ListTile ink splashes
/// always render cleanly with zero outline clutter.
class LuxuryCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? AppColors.darkCard : AppColors.lightCard;

    final content = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.black : AppColors.purplePrimary)
                .withValues(alpha: isDark ? 0.34 : 0.06),
            blurRadius: gilded ? 24 : 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(onTap: onTap, child: content)
            : content,
      ),
    );
  }
}

/// Finite, pumpAndSettle-safe staggered entrance animation (fade + smooth rise).
class LuxuryEntrance extends StatelessWidget {
  const LuxuryEntrance({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 14,
  });

  final Widget child;
  final int delayMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    final totalMs = 320 + delayMs.clamp(0, 260);
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: totalMs),
      curve: Curves.easeOutCubic,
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

/// Borderless tactile luxury button with press-scale physics and ambient glow.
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onPressed != null && !widget.loading;

    final BoxDecoration decoration;
    final Color fgColor;

    if (widget.outlined) {
      fgColor = isDark ? AppColors.darkTextPrimary : AppColors.purplePrimary;
      decoration = BoxDecoration(
        color: isDark
            ? AppColors.darkCard
            : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (isDark ? AppColors.black : AppColors.purplePrimary)
                .withValues(alpha: isDark ? 0.30 : 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      );
    } else if (widget.gold) {
      fgColor = isDark ? AppColors.darkBackground : AppColors.white;
      decoration = BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFE9E4F5)],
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
            color: AppColors.black.withValues(alpha: isDark ? 0.28 : 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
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
            color: AppColors.purplePrimary.withValues(alpha: 0.38),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      );
    }

    return AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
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
                                letterSpacing: 0.15,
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
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutBack,
      tween: Tween(begin: 0.5, end: 1.0),
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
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
      ),
    );
  }
}
