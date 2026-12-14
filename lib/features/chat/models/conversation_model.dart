import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';

class ConversationModel {
  const ConversationModel({
    required this.id,
    required this.peer,
    this.lastMessage,
    this.unreadCount = 0,
    this.isArchived = false,
    this.isFavorite = false,
    required this.lastMessageAt,
  });

  final String id;
  final PeerUser peer;
  final MessageModel? lastMessage;
  final int unreadCount;
  final bool isArchived;
  final bool isFavorite;
  final DateTime lastMessageAt;

  ConversationModel copyWith({
    PeerUser? peer,
    MessageModel? lastMessage,
    int? unreadCount,
    bool? isArchived,
    bool? isFavorite,
    DateTime? lastMessageAt,
  }) {
    return ConversationModel(
      id: id,
      peer: peer ?? this.peer,
      lastMessage: lastMessage ?? this.lastMessage,
      unreadCount: unreadCount ?? this.unreadCount,
      isArchived: isArchived ?? this.isArchived,
      isFavorite: isFavorite ?? this.isFavorite,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    );
  }
}
