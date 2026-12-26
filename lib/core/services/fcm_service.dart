import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:hashchat_supabase/core/services/notification_service.dart';

@pragma('vm:entry-point')
Future<void> hashChatFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Manages Firebase Cloud Messaging (FCM) tokens, permissions, foreground
/// push banners, and incoming call notifications on Android/Web.
class FcmService {
  FcmService({required this.notificationService});

  final NotificationService notificationService;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _msgSub;
  bool _initialized = false;

  Future<void> initializeForUser(String uid) async {
    if (uid.isEmpty || Firebase.apps.isEmpty) return;
    try {
      final messaging = FirebaseMessaging.instance;
      if (!_initialized) {
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          criticalAlert: true,
        );
        FirebaseMessaging.onBackgroundMessage(
          hashChatFirebaseBackgroundHandler,
        );
        _msgSub?.cancel();
        _msgSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
        _initialized = true;
      }

      // ignore: deprecated_member_use
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(uid, token);
      }

      _tokenSub?.cancel();
      // ignore: deprecated_member_use
      _tokenSub = messaging.onTokenRefresh.listen((nextToken) {
        unawaited(_saveToken(uid, nextToken));
      });
    } catch (_) {}
  }

  Future<void> _saveToken(String uid, String token) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('settings')
          .doc('fcm')
          .set(
        {
          'fcm_token': token,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final data = message.data;
    final type = data['type']?.toString() ?? 'message';
    if (type == 'call') {
      notificationService.showIncomingCallNotification(
        callId: data['call_id']?.toString() ?? '${DateTime.now().millisecondsSinceEpoch}',
        callerName: message.notification?.title ?? data['caller_name']?.toString() ?? 'Incoming Call',
        isVideo: data['is_video'] == 'true',
      );
      return;
    }
    final title = message.notification?.title ?? data['sender_name']?.toString() ?? 'HashChat';
    final body = message.notification?.body ?? data['preview']?.toString() ?? 'New message';
    notificationService.showMessageNotification(
      conversationId: data['conversation_id']?.toString() ?? '',
      senderId: data['sender_id']?.toString() ?? '',
      senderName: title,
      messageText: body,
    );
  }

  void dispose() {
    _tokenSub?.cancel();
    _msgSub?.cancel();
  }
}
