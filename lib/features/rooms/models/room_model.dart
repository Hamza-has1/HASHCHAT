enum RoomKind { group, community, channel, broadcast }

class RoomMessageModel {
  const RoomMessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    required this.body,
    required this.createdAt,
    this.eventAt,
  });

  final String id;
  final String roomId;
  final String senderId;
  final String senderName;
  final String body;
  final DateTime createdAt;
  final DateTime? eventAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'room_id': roomId,
        'sender_id': senderId,
        'sender_name': senderName,
        'body': body,
        'created_at': createdAt.toUtc().toIso8601String(),
        'event_at': eventAt?.toUtc().toIso8601String(),
      };

  factory RoomMessageModel.fromJson(Map<String, dynamic> json) {
    final prof = json['profiles'] is Map
        ? Map<String, dynamic>.from(json['profiles'] as Map)
        : null;
    return RoomMessageModel(
      id: json['id']?.toString() ?? '',
      roomId: json['room_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      senderName: prof?['display_name']?.toString() ??
          json['sender_name']?.toString() ??
          'Member',
      body: json['body']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      eventAt: DateTime.tryParse(json['event_at']?.toString() ?? ''),
    );
  }
}

class RoomModel {
  const RoomModel({
    required this.id,
    required this.kind,
    required this.title,
    this.description = '',
    this.avatarColor = '#4E1380',
    required this.ownerId,
    this.parentCommunityId,
    this.inviteCode = '',
    this.isPublic = false,
    this.memberIds = const [],
    required this.createdAt,
  });

  final String id;
  final RoomKind kind;
  final String title;
  final String description;
  final String avatarColor;
  final String ownerId;
  final String? parentCommunityId;
  final String inviteCode;
  final bool isPublic;
  final List<String> memberIds;
  final DateTime createdAt;

  String get kindLabel => switch (kind) {
        RoomKind.group => 'Group',
        RoomKind.community => 'Community',
        RoomKind.channel => 'Channel',
        RoomKind.broadcast => 'Event Broadcast',
      };

  RoomModel copyWith({
    String? title,
    String? description,
    List<String>? memberIds,
  }) {
    return RoomModel(
      id: id,
      kind: kind,
      title: title ?? this.title,
      description: description ?? this.description,
      avatarColor: avatarColor,
      ownerId: ownerId,
      parentCommunityId: parentCommunityId,
      inviteCode: inviteCode,
      isPublic: isPublic,
      memberIds: memberIds ?? this.memberIds,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'title': title,
        'description': description,
        'avatar_color': avatarColor,
        'owner_id': ownerId,
        'parent_community_id': parentCommunityId,
        'invite_code': inviteCode,
        'is_public': isPublic,
        'member_ids': memberIds,
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    final kind = switch ((json['kind'] ?? 'group').toString()) {
      'community' => RoomKind.community,
      'channel' => RoomKind.channel,
      'broadcast' => RoomKind.broadcast,
      _ => RoomKind.group,
    };
    final memRaw = json['member_ids'];
    final members = memRaw is List
        ? memRaw.map((e) => e.toString()).toList()
        : <String>[];
    if (json['owner_id'] != null &&
        !members.contains(json['owner_id'].toString())) {
      members.add(json['owner_id'].toString());
    }
    return RoomModel(
      id: json['id']?.toString() ?? '',
      kind: kind,
      title: json['title']?.toString() ?? 'Room',
      description: json['description']?.toString() ?? '',
      avatarColor: json['avatar_color']?.toString() ?? '#4E1380',
      ownerId: json['owner_id']?.toString() ?? '',
      parentCommunityId: json['parent_community_id']?.toString(),
      inviteCode: json['invite_code']?.toString() ?? '',
      isPublic: json['is_public'] == true,
      memberIds: members,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}
