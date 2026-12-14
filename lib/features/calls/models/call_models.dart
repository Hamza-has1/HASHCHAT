enum CallStatus {
  ringing,
  connected,
  missed,
  declined,
  ended,
}

class CallRecord {
  const CallRecord({
    required this.id,
    this.conversationId,
    required this.peerId,
    required this.peerName,
    required this.peerHandle,
    required this.peerAvatarColor,
    required this.isVideo,
    required this.isOutgoing,
    required this.status,
    required this.startedAt,
    this.durationSeconds = 0,
  });

  final String id;
  final String? conversationId;
  final String peerId;
  final String peerName;
  final String peerHandle;
  final String peerAvatarColor;
  final bool isVideo;
  final bool isOutgoing;
  final CallStatus status;
  final DateTime startedAt;
  final int durationSeconds;

  CallRecord copyWith({
    CallStatus? status,
    int? durationSeconds,
  }) {
    return CallRecord(
      id: id,
      conversationId: conversationId,
      peerId: peerId,
      peerName: peerName,
      peerHandle: peerHandle,
      peerAvatarColor: peerAvatarColor,
      isVideo: isVideo,
      isOutgoing: isOutgoing,
      status: status ?? this.status,
      startedAt: startedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversationId': conversationId,
        'peerId': peerId,
        'peerName': peerName,
        'peerHandle': peerHandle,
        'peerAvatarColor': peerAvatarColor,
        'isVideo': isVideo,
        'isOutgoing': isOutgoing,
        'status': status.name,
        'startedAt': startedAt.toIso8601String(),
        'durationSeconds': durationSeconds,
      };

  factory CallRecord.fromJson(Map<String, dynamic> json) {
    final sName = json['status']?.toString() ?? 'ended';
    return CallRecord(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString(),
      peerId: json['peerId']?.toString() ?? '',
      peerName: json['peerName']?.toString() ?? 'User',
      peerHandle: json['peerHandle']?.toString() ?? 'user',
      peerAvatarColor: json['peerAvatarColor']?.toString() ?? '#4E1380',
      isVideo: json['isVideo'] == true,
      isOutgoing: json['isOutgoing'] == true,
      status: CallStatus.values.firstWhere(
        (e) => e.name == sName,
        orElse: () => CallStatus.ended,
      ),
      startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '') ??
          DateTime.now(),
      durationSeconds:
          int.tryParse(json['durationSeconds']?.toString() ?? '') ?? 0,
    );
  }
}
