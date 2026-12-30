enum StatusMediaKind { text, image, video }

class StatusModel {
  const StatusModel({
    required this.id,
    required this.userId,
    required this.ownerName,
    required this.ownerHandle,
    required this.ownerColorHex,
    required this.mediaKind,
    this.caption = '',
    this.storagePath,
    this.inlineBase64,
    this.localPath,
    this.backgroundHex = '#4E1380',
    this.privacyMode = 'everyone',
    required this.createdAt,
    required this.expiresAt,
    this.viewedByMe = false,
    this.viewerCount = 0,
    this.viewerIds = const [],
    this.reactions = const {},
  });

  final String id;
  final String userId;
  final String ownerName;
  final String ownerHandle;
  final String ownerColorHex;
  final StatusMediaKind mediaKind;
  final String caption;
  final String? storagePath;
  final String? inlineBase64;
  final String? localPath;
  final String backgroundHex;
  final String privacyMode;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool viewedByMe;
  final int viewerCount;
  final List<String> viewerIds;
  final Map<String, String> reactions;

  bool get isExpired => DateTime.now().toUtc().isAfter(expiresAt.toUtc());

  String get remainingLabel {
    final diff = expiresAt.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative) return 'Expired';
    if (diff.inHours >= 1) return '${diff.inHours}h ${diff.inMinutes % 60}m left';
    return '${diff.inMinutes.clamp(1, 59)}m left';
  }

  StatusModel copyWith({
    bool? viewedByMe,
    int? viewerCount,
    List<String>? viewerIds,
    Map<String, String>? reactions,
    String? localPath,
  }) {
    return StatusModel(
      id: id,
      userId: userId,
      ownerName: ownerName,
      ownerHandle: ownerHandle,
      ownerColorHex: ownerColorHex,
      mediaKind: mediaKind,
      caption: caption,
      storagePath: storagePath,
      inlineBase64: inlineBase64,
      localPath: localPath ?? this.localPath,
      backgroundHex: backgroundHex,
      privacyMode: privacyMode,
      createdAt: createdAt,
      expiresAt: expiresAt,
      viewedByMe: viewedByMe ?? this.viewedByMe,
      viewerCount: viewerCount ?? this.viewerCount,
      viewerIds: viewerIds ?? this.viewerIds,
      reactions: reactions ?? this.reactions,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'owner_name': ownerName,
        'owner_handle': ownerHandle,
        'owner_color': ownerColorHex,
        'media_kind': mediaKind.name,
        'caption': caption,
        'storage_path': storagePath,
        'inline_base64': inlineBase64,
        'local_path': localPath,
        'background_hex': backgroundHex,
        'privacy_mode': privacyMode,
        'created_at': createdAt.toUtc().toIso8601String(),
        'expires_at': expiresAt.toUtc().toIso8601String(),
        'viewed_by_me': viewedByMe,
        'viewer_count': viewerCount,
        'viewer_ids': viewerIds,
        'reactions': reactions,
      };

  factory StatusModel.fromJson(
    Map<String, dynamic> json, {
    String? fallbackName,
    String? fallbackHandle,
    String? fallbackColor,
    bool viewedByMe = false,
    int viewerCount = 0,
  }) {
    final kindRaw = (json['media_kind'] ?? 'text').toString();
    final kind = switch (kindRaw) {
      'image' => StatusMediaKind.image,
      'video' => StatusMediaKind.video,
      _ => StatusMediaKind.text,
    };
    final created = DateTime.tryParse(json['created_at']?.toString() ?? '') ??
        DateTime.now().toUtc();
    final expires = DateTime.tryParse(json['expires_at']?.toString() ?? '') ??
        created.add(const Duration(hours: 24));
    final profile = json['profiles'] is Map
        ? Map<String, dynamic>.from(json['profiles'] as Map)
        : null;
    final rawViewers = json['viewer_ids'];
    final viewerIds = rawViewers is List
        ? rawViewers.map((e) => e.toString()).toList()
        : const <String>[];
    final rawReactions = json['reactions'];
    final reactions = rawReactions is Map
        ? rawReactions.map((k, v) => MapEntry(k.toString(), v.toString()))
        : const <String, String>{};
    final parsedCount = (json['viewer_count'] as num?)?.toInt() ?? viewerCount;

    return StatusModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      ownerName: profile?['display_name']?.toString() ??
          json['owner_name']?.toString() ??
          fallbackName ??
          'HashChat User',
      ownerHandle: profile?['handle']?.toString() ??
          json['owner_handle']?.toString() ??
          fallbackHandle ??
          'user',
      ownerColorHex: profile?['avatar_color']?.toString() ??
          json['owner_color']?.toString() ??
          fallbackColor ??
          '#4E1380',
      mediaKind: kind,
      caption: json['caption']?.toString() ?? '',
      storagePath: json['storage_path']?.toString(),
      inlineBase64: json['inline_base64']?.toString(),
      localPath: json['local_path']?.toString(),
      backgroundHex: json['background_hex']?.toString() ?? '#4E1380',
      privacyMode: json['privacy_mode']?.toString() ?? 'everyone',
      createdAt: created,
      expiresAt: expires,
      viewedByMe: json['viewed_by_me'] == true || viewedByMe,
      viewerCount: parsedCount > viewerIds.length ? parsedCount : viewerIds.length,
      viewerIds: viewerIds,
      reactions: reactions,
    );
  }
}
