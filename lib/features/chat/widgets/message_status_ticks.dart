import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class MessageStatusTicks extends StatelessWidget {
  const MessageStatusTicks({
    super.key,
    required this.isPending,
    required this.isDelivered,
    required this.isRead,
    this.onDarkBubble = true,
  });

  final bool isPending;
  final bool isDelivered;
  final bool isRead;
  final bool onDarkBubble;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = onDarkBubble
        ? AppColors.white.withValues(alpha: 0.72)
        : (isDark
            ? AppColors.white.withValues(alpha: 0.65)
            : AppColors.lightTextSecondary);

    final Icon tickIcon;
    if (isPending) {
      tickIcon = Icon(
        Icons.schedule_rounded,
        key: const ValueKey('pending'),
        size: 14,
        color: muted,
      );
    } else if (isRead) {
      tickIcon = Icon(
        Icons.done_all_rounded,
        key: const ValueKey('read'),
        size: 16,
        color: onDarkBubble ? AppColors.tickRead : AppColors.tickReadLight,
      );
    } else if (isDelivered) {
      tickIcon = Icon(
        Icons.done_all_rounded,
        key: const ValueKey('delivered'),
        size: 15,
        color: muted,
      );
    } else {
      tickIcon = Icon(
        Icons.done_rounded,
        key: const ValueKey('sent'),
        size: 15,
        color: muted,
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, anim) => ScaleTransition(
        scale: Tween<double>(begin: 0.8, end: 1.0).animate(anim),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: tickIcon,
    );
  }
}
