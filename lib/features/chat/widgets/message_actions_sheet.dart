import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';

Future<void> showMessageActionsSheet(
  BuildContext context, {
  required MessageModel message,
  required bool isMine,
  required ValueChanged<String> onReact,
  required VoidCallback onReply,
  required VoidCallback onStar,
  required VoidCallback onPin,
  VoidCallback? onForward,
  VoidCallback? onSelect,
  VoidCallback? onEdit,
  VoidCallback? onDeleteForEveryone,
}) async {
  const emojis = ['👍', '💜', '😂', '😮', '😢', '🙏'];
  final isDark = Theme.of(context).brightness == Brightness.dark;

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: emojis.map((e) {
                return InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    onReact(e);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      shape: BoxShape.circle,
                    ),
                    child: Text(e, style: const TextStyle(fontSize: 22)),
                  ),
                );
              }).toList(),
            ),
            const Divider(height: 20),
            ListTile(
              leading: const Icon(Icons.reply_rounded),
              title: const Text('Reply'),
              onTap: () {
                Navigator.of(ctx).pop();
                onReply();
              },
            ),
            if (!message.deletedForEveryone)
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy text'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: message.text));
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied')),
                  );
                },
              ),
            ListTile(
              leading: Icon(
                message.starred ? Icons.star_border_rounded : Icons.star_rounded,
              ),
              title: Text(message.starred ? 'Unstar message' : 'Star message'),
              onTap: () {
                Navigator.of(ctx).pop();
                onStar();
              },
            ),
            ListTile(
              leading: const Icon(Icons.push_pin_outlined),
              title: Text(message.pinned ? 'Unpin message' : 'Pin message'),
              onTap: () {
                Navigator.of(ctx).pop();
                onPin();
              },
            ),
            if (!message.deletedForEveryone && onForward != null)
              ListTile(
                leading: const Icon(Icons.shortcut_rounded),
                title: const Text('Forward'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onForward();
                },
              ),
            if (onSelect != null)
              ListTile(
                leading: const Icon(Icons.checklist_rounded),
                title: const Text('Select messages'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onSelect();
                },
              ),
            if (isMine && !message.deletedForEveryone && onEdit != null)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit message'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onEdit();
                },
              ),
            if (isMine &&
                !message.deletedForEveryone &&
                onDeleteForEveryone != null)
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text(
                  'Delete for everyone',
                  style: TextStyle(color: AppColors.danger),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  onDeleteForEveryone();
                },
              ),
          ],
        ),
      );
    },
  );
}
