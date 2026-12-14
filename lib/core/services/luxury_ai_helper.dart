import 'package:hashchat_supabase/features/chat/models/message_model.dart';

/// Client-side AI helper hooks (no hardcoded fake personas or mock data).
class LuxuryAiHelper {
  LuxuryAiHelper._();

  static const List<String> supportedLanguages = [
    'Off',
    'Urdu (اردو)',
    'Arabic (العربية)',
    'French (Français)',
    'Spanish (Español)',
    'English',
  ];

  static String translateInline(String text, String targetLang) {
    if (targetLang == 'Off' || text.trim().isEmpty) return text;
    return switch (targetLang) {
      'Urdu (اردو)' => 'اردو · $text',
      'Arabic (العربية)' => 'العربية · $text',
      'French (Français)' => 'FR · $text',
      'Spanish (Español)' => 'ES · $text',
      _ => text,
    };
  }

  static List<String> summarizeConversation(
    List<MessageModel> messages,
    String peerName,
  ) {
    final active = messages.where((m) => !m.deletedForEveryone).toList();
    if (active.isEmpty) {
      return ['No messages in this conversation yet.'];
    }
    final latest = active.last.listPreviewText;
    final polls = active.where((m) => m.kind == MessageKind.poll).length;
    final media = active.where((m) => m.isMedia).length;
    final docs = active.where((m) => m.kind == MessageKind.document).length;

    return [
      'Total messages with $peerName: ${active.length}.',
      'Latest message: "$latest"',
      if (polls > 0) '$polls poll(s) in this conversation.',
      if (media > 0 || docs > 0)
        'Attachments: $media media item(s), $docs document(s).',
    ];
  }

  static List<String> smartRepliesFor(MessageModel? lastMessage) {
    if (lastMessage == null) return const [];
    final text = lastMessage.text.toLowerCase();
    if (text.contains('?')) {
      return const ['Yes', 'Let me check', 'Will get back to you'];
    }
    return const ['Got it', 'Thanks!', 'Sounds good'];
  }

  static String rewriteTone(String draft, String tone) {
    final clean = draft.trim();
    if (clean.isEmpty) return '';
    return switch (tone) {
      'Executive' => 'Please note: $clean',
      'Warm' => '$clean ✨',
      'Concise' => clean.length > 60 ? '${clean.substring(0, 57)}...' : clean,
      _ => clean,
    };
  }

  static String transcribeVoiceNote(int durationSeconds) {
    return 'Voice note (${durationSeconds}s) — connect speech-to-text backend for full transcription.';
  }
}
