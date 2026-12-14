import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class AvatarColorSelector extends StatelessWidget {
  const AvatarColorSelector({
    super.key,
    required this.selectedHex,
    required this.onSelected,
  });

  final String selectedHex;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: AppColors.avatarPaletteHex.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, i) {
          final hex = AppColors.avatarPaletteHex[i];
          final fill = AppColors.fromHex(hex);
          final isWhite = fill == AppColors.white;
          final selected = hex == selectedHex;

          return GestureDetector(
            onTap: () => onSelected(hex),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: fill,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (selected ? AppColors.purpleBright : AppColors.black)
                        .withValues(alpha: selected ? 0.35 : 0.14),
                    blurRadius: selected ? 14 : 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: selected
                  ? Icon(
                      Icons.check_rounded,
                      color: isWhite ? AppColors.purplePrimary : AppColors.white,
                      size: 20,
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}
