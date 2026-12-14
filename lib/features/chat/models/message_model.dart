import 'dart:convert';

enum MessageKind {
  text,
  sticker,
  image,
  video,
  voice,
  viewOnceConsumed,
  poll,
  location,
  document,
  contact,
  videoNote,
}

class MessageModel {
  const MessageModel({
    required this.id,
    required this.clientMsgId,
    required this.conversationId,
    required this.senderId,
    required this.recipientId,
    required this.text,
    this.kind = MessageKind.text,
    this.mediaUrl,
    this.storagePath,
    this.inlineBase64,
    this.stickerId,
    this.viewOnce = false,
    this.durationSeconds = 0,
    this.replyToId,
    this.reactions = const {},
    this.pinned = false,
    this.starred = false,
    this.editedAt,
    this.deletedForEveryone = false,
    this.deliveredAt,
    this.readAt,
    required this.createdAt,
    this.isPending = false,
    this.isSilent = false,
    this.isForwarded = false,
    this.scheduledFor,
    this.transcript,
    this.metadata = const {},
  });

  static const String wirePrefix = '__HC_V2__:';
  static const String viewedSentinel = '__HC_VIEWED__';

  final String id;
  final String clientMsgId;
  final String conversationId;
  final String senderId;
  final String recipientId;
  final String text;
  final MessageKind kind;
  final String? mediaUrl;
  final String? storagePath;
  final String? inlineBase64;
  final String? stickerId;
  final bool viewOnce;
  final int durationSeconds;
  final String? replyToId;
  final Map<String, String> reactions;
  final bool pinned;
  final bool starred;
  final DateTime? editedAt;
  final bool deletedForEveryone;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final DateTime createdAt;
  final bool isPending;
  final bool isSilent;
  final bool isForwarded;
  final DateTime? scheduledFor;
  final String? transcript;
  final Map<String, dynamic> metadata;

  bool get isDelivered => deliveredAt != null;
  bool get isRead => readAt != null;
  bool get isMedia =>
      kind == MessageKind.image ||
      kind == MessageKind.video ||
      kind == MessageKind.voice ||
      kind == MessageKind.videoNote;

  String get listPreviewText {
    if (deletedForEveryone) return 'This message was deleted';
    return switch (kind) {
      MessageKind.sticker => 'Sticker',
      MessageKind.image => viewOnce ? 'View-once photo' : 'Photo',
      MessageKind.video => viewOnce ? 'View-once video' : 'Video',
      MessageKind.voice =>
        'Voice note (${durationSeconds > 0 ? '${durationSeconds}s' : '0:01'})',
      MessageKind.videoNote =>
        'Video note (${durationSeconds > 0 ? '${durationSeconds}s' : '0:12'})',
      MessageKind.viewOnceConsumed => 'Opened media',
      MessageKind.poll => 'Poll: ${metadata['question'] ?? text}',
      MessageKind.location =>
        metadata['live'] == true ? 'Live Location' : 'Location: $text',
      MessageKind.document => 'Document: ${metadata['fileName'] ?? text}',
      MessageKind.contact => 'Contact: ${metadata['contactName'] ?? text}',
      MessageKind.text => text,
    };
  }

  MessageModel copyWith({
    String? id,
    String? text,
    MessageKind? kind,
    String? mediaUrl,
    String? storagePath,
    String? inlineBase64,
    String? stickerId,
    bool? viewOnce,
    int? durationSeconds,
    Map<String, String>? reactions,
    bool? pinned,
    bool? starred,
    DateTime? editedAt,
    bool? deletedForEveryone,
    DateTime? deliveredAt,
    DateTime? readAt,
    DateTime? createdAt,
    bool? isPending,
    bool? isSilent,
    bool? isForwarded,
    DateTime? scheduledFor,
    String? transcript,
    Map<String, dynamic>? metadata,
  }) {
    return MessageModel(
      id: id ?? this.id,
      clientMsgId: clientMsgId,
      conversationId: conversationId,
      senderId: senderId,
      recipientId: recipientId,
      text: text ?? this.text,
      kind: kind ?? this.kind,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      storagePath: storagePath ?? this.storagePath,
      inlineBase64: inlineBase64 ?? this.inlineBase64,
      stickerId: stickerId ?? this.stickerId,
      viewOnce: viewOnce ?? this.viewOnce,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      replyToId: replyToId,
      reactions: reactions ?? this.reactions,
      pinned: pinned ?? this.pinned,
      starred: starred ?? this.starred,
      editedAt: editedAt ?? this.editedAt,
      deletedForEveryone: deletedForEveryone ?? this.deletedForEveryone,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
      isPending: isPending ?? this.isPending,
      isSilent: isSilent ?? this.isSilent,
      isForwarded: isForwarded ?? this.isForwarded,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      transcript: transcript ?? this.transcript,
      metadata: metadata ?? this.metadata,
    );
  }

  static String encodeBody({
    required MessageKind kind,
    String text = '',
    String? mediaUrl,
    String? storagePath,
    String? inlineBase64,
    String? stickerId,
    bool viewOnce = false,
    int durationSeconds = 0,
    bool isSilent = false,
    bool isForwarded = false,
    String? transcript,
    Map<String, dynamic> metadata = const {},
  }) {
    if (kind == MessageKind.text &&
        !isSilent &&
        !isForwarded &&
        metadata.isEmpty) {
      return text;
    }
    if (kind == MessageKind.viewOnceConsumed) return viewedSentinel;

    final map = <String, dynamic>{
      'k': kind.name,
      if (text.isNotEmpty) 't': text,
      'u': ?mediaUrl,
      'sp': ?storagePath,
      'b64': ?inlineBase64,
      'sk': ?stickerId,
      if (viewOnce) 'vo': true,
      if (durationSeconds > 0) 'd': durationSeconds,
      if (isSilent) 'sl': true,
      if (isForwarded) 'fw': true,
      'tr': ?transcript,
      if (metadata.isNotEmpty) 'meta': metadata,
    };
    return '$wirePrefix${jsonEncode(map)}';
  }

  static ({
    MessageKind kind,
    String text,
    String? mediaUrl,
    String? storagePath,
    String? inlineBase64,
    String? stickerId,
    bool viewOnce,
    int durationSeconds,
    bool isSilent,
    bool isForwarded,
    String? transcript,
    Map<String, dynamic> metadata,
  }) decodeBody(String rawBody, {required bool deleted}) {
    if (deleted) {
      return (
        kind: MessageKind.text,
        text: 'This message was deleted',
        mediaUrl: null,
        storagePath: null,
        inlineBase64: null,
        stickerId: null,
        viewOnce: false,
        durationSeconds: 0,
        isSilent: false,
        isForwarded: false,
        transcript: null,
        metadata: const {},
      );
    }
    if (rawBody == viewedSentinel) {
      return (
        kind: MessageKind.viewOnceConsumed,
        text: 'Opened',
        mediaUrl: null,
        storagePath: null,
        inlineBase64: null,
        stickerId: null,
        viewOnce: true,
        durationSeconds: 0,
        isSilent: false,
        isForwarded: false,
        transcript: null,
        metadata: const {},
      );
    }
    if (rawBody.startsWith(wirePrefix)) {
      try {
        final rawJson = rawBody.substring(wirePrefix.length);
        final map = Map<String, dynamic>.from(jsonDecode(rawJson) as Map);
        final kindName = map['k']?.toString() ?? 'text';
        final kind = MessageKind.values.firstWhere(
          (e) => e.name == kindName,
          orElse: () => MessageKind.text,
        );
        return (
          kind: kind,
          text: map['t']?.toString() ?? '',
          mediaUrl: map['u']?.toString(),
          storagePath: map['sp']?.toString(),
          inlineBase64: map['b64']?.toString(),
          stickerId: map['sk']?.toString(),
          viewOnce: map['vo'] == true,
          durationSeconds: int.tryParse(map['d']?.toString() ?? '') ?? 0,
          isSilent: map['sl'] == true,
          isForwarded: map['fw'] == true,
          transcript: map['tr']?.toString(),
          metadata: map['meta'] is Map
              ? Map<String, dynamic>.from(map['meta'] as Map)
              : const {},
        );
      } catch (_) {}
    }
    return (
      kind: MessageKind.text,
      text: rawBody,
      mediaUrl: null,
      storagePath: null,
      inlineBase64: null,
      stickerId: null,
      viewOnce: false,
      durationSeconds: 0,
      isSilent: false,
      isForwarded: false,
      transcript: null,
      metadata: const {},
    );
  }

  static Map<String, String> parseReactions(dynamic raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), v.toString()));
    }
    return const {};
  }
}
