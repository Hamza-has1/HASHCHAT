import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';

class HashChatSticker {
  const HashChatSticker({
    required this.id,
    required this.emoji,
    required this.label,
  });

  final String id;
  final String emoji;
  final String label;
}

const List<HashChatSticker> hashChatStickers = [
  HashChatSticker(id: 'hey', emoji: '👋', label: 'HELLO!'),
  HashChatSticker(id: 'love', emoji: '💜', label: 'LOVE IT'),
  HashChatSticker(id: 'ok', emoji: '👌', label: 'OKAY'),
  HashChatSticker(id: 'lol', emoji: '😂', label: 'HAHAHA'),
  HashChatSticker(id: 'fire', emoji: '🔥', label: 'ON FIRE'),
  HashChatSticker(id: 'omw', emoji: '🚀', label: 'ON MY WAY'),
  HashChatSticker(id: 'thanks', emoji: '🙏', label: 'THANKS!'),
  HashChatSticker(id: 'cool', emoji: '😎', label: 'COOL'),
  HashChatSticker(id: 'brb', emoji: '⏳', label: 'BRB'),
  HashChatSticker(id: 'done', emoji: '✅', label: 'DONE'),
  HashChatSticker(id: 'wait', emoji: '✋', label: 'WAIT'),
  HashChatSticker(id: 'gg', emoji: '🏆', label: 'AWESOME'),
];

HashChatSticker findStickerById(String? id) {
  return hashChatStickers.firstWhere(
    (s) => s.id == id,
    orElse: () => hashChatStickers.first,
  );
}

class EmojiStickerPicker extends StatefulWidget {
  const EmojiStickerPicker({
    super.key,
    required this.onEmojiSelected,
    required this.onStickerSelected,
    this.initialTab = 0,
  });

  final ValueChanged<String> onEmojiSelected;
  final ValueChanged<HashChatSticker> onStickerSelected;
  final int initialTab;

  @override
  State<EmojiStickerPicker> createState() => _EmojiStickerPickerState();
}

class _EmojiStickerPickerState extends State<EmojiStickerPicker> {
  late int _tabIndex;
  int _emojiCatIndex = 0;

  static const _categories = [
    (
      'Smileys',
      [
        '😀', '😃', '😄', '😁', '😆', '😅', '🤣', '😂',
        '🙂', '😉', '😊', '😇', '🥰', '😍', '🤩', '😘',
        '😋', '😛', '😜', '🤪', '😎', '🤓', '🧐', '🥳',
        '😏', '😒', '😔', '😢', '😭', '😤', '🤯', '😴',
      ],
    ),
    (
      'Hands & Hearts',
      [
        '👍', '👎', '👌', '✌️', '🤞', '🤟', '🤘', '👏',
        '🙌', '🙏', '🤝', '💪', '👋', '🤚', '✋', '🫶',
        '💜', '🖤', '🤍', '💯', '✨', '🔥', '⚡', '🌟',
      ],
    ),
    (
      'Activities',
      [
        '🎉', '🎊', '🏆', '🥇', '🎯', '🚀', '💎', '📌',
        '📞', '📹', '🎙️', '📷', '🎧', '🎵', '☕', '🍕',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.black : AppColors.white;
    final borderCol = isDark ? AppColors.darkDivider : AppColors.lightDivider;

    return Container(
      height: 276,
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: borderCol)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                _TabPill(
                  label: 'Emoji',
                  icon: Icons.emoji_emotions_outlined,
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                const SizedBox(width: 8),
                _TabPill(
                  label: 'Stickers',
                  icon: Icons.sticky_note_2_outlined,
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
                const Spacer(),
                if (_tabIndex == 0)
                  for (var i = 0; i < _categories.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _emojiCatIndex = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _emojiCatIndex == i
                                ? AppColors.purplePrimary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _categories[i].$2.first,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _tabIndex == 0
                  ? GridView.builder(
                      key: ValueKey('emoji_$_emojiCatIndex'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 8,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      itemCount: _categories[_emojiCatIndex].$2.length,
                      itemBuilder: (_, i) {
                        final em = _categories[_emojiCatIndex].$2[i];
                        return InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => widget.onEmojiSelected(em),
                          child: Center(
                            child: Text(
                              em,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        );
                      },
                    )
                  : GridView.builder(
                      key: const ValueKey('stickers'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.95,
                      ),
                      itemCount: hashChatStickers.length,
                      itemBuilder: (_, i) {
                        final st = hashChatStickers[i];
                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => widget.onStickerSelected(st),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.purplePrimary
                                      .withValues(alpha: 0.28)
                                  : AppColors.purpleTintLight,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.purplePrimary
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  st.emoji,
                                  style: const TextStyle(fontSize: 28),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  st.label,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? AppColors.white
                                        : AppColors.purplePrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.purplePrimary
              : (isDark ? AppColors.darkIncomingBubble : AppColors.lightCard),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? AppColors.white
                  : (isDark ? AppColors.white : AppColors.black),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected
                    ? AppColors.white
                    : (isDark ? AppColors.white : AppColors.black),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
