class AuthUser {
  const AuthUser({
    required this.id,
    required this.handle,
    required this.displayName,
    required this.about,
    required this.avatarColor,
    this.isOnline = true,
    this.lastSeenAt,
  });

  final String id;
  final String handle;
  final String displayName;
  final String about;
  final String avatarColor;
  final bool isOnline;
  final DateTime? lastSeenAt;

  AuthUser copyWith({
    String? displayName,
    String? about,
    String? avatarColor,
    bool? isOnline,
    DateTime? lastSeenAt,
  }) {
    return AuthUser(
      id: id,
      handle: handle,
      displayName: displayName ?? this.displayName,
      about: about ?? this.about,
      avatarColor: avatarColor ?? this.avatarColor,
      isOnline: isOnline ?? this.isOnline,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'handle': handle,
        'display_name': displayName,
        'about': about,
        'avatar_color': avatarColor,
        'is_online': isOnline,
        'last_seen_at': lastSeenAt?.toUtc().toIso8601String(),
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id']?.toString() ?? '',
      handle: json['handle']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      about: json['about']?.toString() ?? '',
      avatarColor: json['avatar_color']?.toString() ?? '#7C3AED',
      isOnline: json['is_online'] == true,
      lastSeenAt: json['last_seen_at'] != null
          ? DateTime.tryParse(json['last_seen_at'].toString())?.toLocal()
          : null,
    );
  }
}

class PeerUser {
  const PeerUser({
    required this.id,
    required this.handle,
    required this.displayName,
    required this.about,
    required this.avatarColor,
    this.isOnline = false,
    this.lastSeenAt,
  });

  final String id;
  final String handle;
  final String displayName;
  final String about;
  final String avatarColor;
  final bool isOnline;
  final DateTime? lastSeenAt;

  PeerUser copyWith({
    String? displayName,
    String? about,
    String? avatarColor,
    bool? isOnline,
    DateTime? lastSeenAt,
  }) {
    return PeerUser(
      id: id,
      handle: handle,
      displayName: displayName ?? this.displayName,
      about: about ?? this.about,
      avatarColor: avatarColor ?? this.avatarColor,
      isOnline: isOnline ?? this.isOnline,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'handle': handle,
        'display_name': displayName,
        'about': about,
        'avatar_color': avatarColor,
        'is_online': isOnline,
        'last_seen_at': lastSeenAt?.toUtc().toIso8601String(),
      };

  factory PeerUser.fromJson(Map<String, dynamic> json) {
    final seenUtc = json['last_seen_at'] != null
        ? DateTime.tryParse(json['last_seen_at'].toString())?.toUtc()
        : null;
    final rawOnline = json['is_online'] == true;
    final freshOnline = rawOnline &&
        (seenUtc == null ||
            DateTime.now().toUtc().difference(seenUtc).inSeconds <= 90);
    return PeerUser(
      id: json['id']?.toString() ?? '',
      handle: json['handle']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      about: json['about']?.toString() ?? '',
      avatarColor: json['avatar_color']?.toString() ?? '#7C3AED',
      isOnline: freshOnline,
      lastSeenAt: seenUtc?.toLocal(),
    );
  }
}
