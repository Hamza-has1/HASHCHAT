import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class HandleInputField extends StatelessWidget {
  const HandleInputField({
    super.key,
    required this.controller,
    this.onChanged,
    this.helperText,
    this.isAvailable,
    this.isChecking = false,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final String? helperText;
  final bool? isAvailable;
  final bool isChecking;

  @override
  Widget build(BuildContext context) {
    Widget? suffix;
    if (isChecking) {
      suffix = const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    } else if (isAvailable == true) {
      suffix = const Icon(Icons.check_circle_rounded, color: AppColors.purplePrimary);
    } else if (isAvailable == false) {
      suffix = const Icon(Icons.cancel_rounded, color: AppColors.danger);
    }

    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      autocorrect: false,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: 'Unique Handle',
        hintText: 'ali_khan',
        prefixText: '@',
        prefixIcon: const Icon(Icons.alternate_email_rounded),
        suffixIcon: suffix,
        helperText:
            helperText ?? '3-24 chars: lowercase letters, numbers, underscores',
      ),
      validator: (val) {
        final cleaned = (val ?? '').trim().toLowerCase().replaceFirst(RegExp(r'^@+'), '');
        if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(cleaned)) {
          return 'Use 3-24 characters (a-z, 0-9, _)';
        }
        return null;
      },
    );
  }
}
