import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hashchat_supabase/core/services/notification_service.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/auth/services/auth_service.dart';
import 'package:hashchat_supabase/features/chat/models/conversation_model.dart';
import 'package:hashchat_supabase/features/chat/models/message_model.dart';
import 'package:hashchat_supabase/features/chat/services/media_service.dart';
import 'package:hashchat_supabase/features/settings/services/settings_service.dart';

/// Production worldwide real-time Cloud Firestore messaging, presence,
/// typing, read-receipt (Blue Ticks), and WebRTC call-signaling controller,
/// with clean local persistence cache and offline test mode (`useFirebase: false`).
class ChatService extends ChangeNotifier {
  ChatService({
    required this.authService,
    this.notificationService,
    this.settingsService,
    this.mediaService,
    this.usePersistentStorage = true,
    this.useFirebase = true,
  });

  final AuthService authService;
  final NotificationService? notificationService;
  final SettingsService? settingsService;
  final MediaService? mediaService;
  final bool usePersistentStorage;
  final bool useFirebase;

  void Function(Map<String, dynamic> payload)? onCallSignal;
  bool isAppInForeground = true;
  String? lastSendError;

  static const String callSignalPrefix = '__HC_CALL_SIG__:';
  static const String _kMsgCacheKey = 'hc_messages_cache_v4';
  static const String _kConvCacheKey = 'hc_conversations_cache_v2';
  static const String _kOutboxCacheKey = 'hc_pending_outbox_v1';
  static final _rng = Random.secure();

  List<ConversationModel> _conversations = [];
  final Map<String, List<MessageModel>> _messagesByConv = {};
  final Map<String, PeerUser> _peerByConv = {};
  final Map<String, bool> _typingByConv = {};
  final Map<String, String> _draftsByConv = {};
  final List<({String convId, PeerUser peer, MessageModel msg})> _pendingOutbox = [];
  final Set<String> _starredIds = {};
  String? _activeConvId;
  bool _loadingChats = false;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _convsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _signalsSub;
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _msgSubs = {};
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
      _peerSubs = {};

  bool get _firebaseReady => useFirebase && Firebase.apps.isNotEmpty;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  static Map<String, dynamic> unwrapBroadcastPayload(Map<String, dynamic> raw) {
    if (raw['payload'] is Map) {
      return Map<String, dynamic>.from(raw['payload'] as Map);
    }
    return raw;
  }

  static String deterministicConvId(String uidA, String uidB) {
    return uidA.compareTo(uidB) <= 0 ? '${uidA}_$uidB' : '${uidB}_$uidA';
  }

  List<ConversationModel> get conversations => _conversations;
  bool get isLoadingChats => _loadingChats;
  String? get activeConversationId => _activeConvId;
  int get pendingOutboxCount => _pendingOutbox.length;

  List<MessageModel> messagesFor(String convId) {
    final list = _messagesByConv[convId] ?? const [];
    return list.where((m) => !m.text.startsWith(callSignalPrefix)).toList();
  }

  bool isPeerTyping(String convId) => _typingByConv[convId] == true;
  PeerUser? peerForConversation(String convId) => _peerByConv[convId];
  PeerUser? peerForUid(String uid) {
    for (final peer in _peerByConv.values) {
      if (peer.id == uid) return peer;
    }
    return null;
  }

  String draftFor(String convId) => _draftsByConv[convId] ?? '';

  void saveDraft(String convId, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      if (_draftsByConv.remove(convId) != null) {
        notifyListeners();
      }
    } else if (_draftsByConv[convId] != trimmed) {
      _draftsByConv[convId] = trimmed;
      notifyListeners();
    }
  }

  void setActiveConversation(String? convId) {
    _activeConvId = convId;
    if (convId != null && _firebaseReady) {
      _subscribeMessages(convId);
    }
  }

  static String _newUuidV4() {
    final b = List<int>.generate(16, (_) => _rng.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String hex(int i) => b[i].toRadixString(16).padLeft(2, '0');
    return '${hex(0)}${hex(1)}${hex(2)}${hex(3)}-'
        '${hex(4)}${hex(5)}-'
        '${hex(6)}${hex(7)}-'
        '${hex(8)}${hex(9)}-'
        '${hex(10)}${hex(11)}${hex(12)}${hex(13)}${hex(14)}${hex(15)}';
  }

  Future<void> preloadLocalCaches() async {
    await _loadConversationsCache();
    await _loadMessagesCache();
    await _loadPendingOutbox();
  }

  Future<void> startSession() async {
    final me = authService.currentUser;
    if (me == null) return;
    await preloadLocalCaches();
    await loadConversations();
    if (_firebaseReady) {
      _subscribeConversations(me.id);
      _subscribeCallSignals(me.id);
    }
    unawaited(notificationService?.startNativeKeepAlive());
    unawaited(authService.pushPresenceNow(force: true));
  }

  void _subscribePeerPresence(String convId, String peerId) {
    if (!_firebaseReady || _peerSubs.containsKey(peerId)) return;
    _peerSubs[peerId] =
        _db.collection('users').doc(peerId).snapshots().listen((doc) {
      if (!doc.exists || doc.data() == null) return;
      final data = Map<String, dynamic>.from(doc.data()!);
      data['id'] = doc.id;
      final updatedPeer = PeerUser.fromJson(data);
      for (final entry in _peerByConv.entries.toList()) {
        if (entry.value.id == peerId) {
          _peerByConv[entry.key] = updatedPeer;
        }
      }
      var changed = false;
      for (var i = 0; i < _conversations.length; i++) {
        if (_conversations[i].peer.id == peerId) {
          _conversations[i] = _conversations[i].copyWith(peer: updatedPeer);
          changed = true;
        }
      }
      if (changed) notifyListeners();
    }, onError: (_) {});
  }

  void _subscribeConversations(String myUid) {
    _convsSub?.cancel();
    _convsSub = _db
        .collection('conversations')
        .where('participants', arrayContains: myUid)
        .snapshots()
        .listen(
      (snap) {
        final existingById = {for (final c in _conversations) c.id: c};
        final nextList = <ConversationModel>[];

        for (final doc in snap.docs) {
          final data = doc.data();
          final convId = doc.id;
          final participants = (data['participants'] is List)
              ? (data['participants'] as List).map((e) => e.toString()).toList()
              : const <String>[];
          final peerId = participants.firstWhere(
            (id) => id != myUid,
            orElse: () => '',
          );
          if (peerId.isEmpty) continue;

          final profiles = data['participant_profiles'] is Map
              ? Map<String, dynamic>.from(data['participant_profiles'] as Map)
              : const <String, dynamic>{};
          final rawPeer = profiles[peerId] is Map
              ? Map<String, dynamic>.from(profiles[peerId] as Map)
              : <String, dynamic>{'id': peerId, 'handle': 'user', 'display_name': 'User'};
          rawPeer['id'] = peerId;

          final cachedPeer = _peerByConv[convId];
          final peer = cachedPeer != null && cachedPeer.id == peerId
              ? cachedPeer
              : PeerUser.fromJson(rawPeer);
          _peerByConv[convId] = peer;
          _subscribePeerPresence(convId, peerId);

          final typingMap = data['typing'] is Map
              ? Map<String, dynamic>.from(data['typing'] as Map)
              : const <String, dynamic>{};
          _typingByConv[convId] = typingMap[peerId] == true;

          final unreadMap = data['unread_counts'] is Map
              ? Map<String, dynamic>.from(data['unread_counts'] as Map)
              : const <String, dynamic>{};
          final unread = (_activeConvId == convId)
              ? 0
              : (unreadMap[myUid] as num?)?.toInt() ?? 0;

          MessageModel? lastMsg;
          if (data['last_message'] is Map) {
            lastMsg = _decodeRow(
              Map<String, dynamic>.from(data['last_message'] as Map),
            );
          } else {
            lastMsg = existingById[convId]?.lastMessage;
          }

          final lastAt = DateTime.tryParse(
                data['last_message_at']?.toString() ?? '',
              )?.toLocal() ??
              lastMsg?.createdAt ??
              DateTime.now();

          final prev = existingById[convId];
          final archivedMap = data['archived_by'] is Map
              ? Map<String, dynamic>.from(data['archived_by'] as Map)
              : null;
          final favoriteMap = data['favorite_by'] is Map
              ? Map<String, dynamic>.from(data['favorite_by'] as Map)
              : null;
          final isArchived = archivedMap != null && archivedMap.containsKey(myUid)
              ? archivedMap[myUid] == true
              : (prev?.isArchived ?? false);
          final isFavorite = favoriteMap != null && favoriteMap.containsKey(myUid)
              ? favoriteMap[myUid] == true
              : (prev?.isFavorite ?? false);
          nextList.add(
            ConversationModel(
              id: convId,
              peer: peer,
              lastMessage: lastMsg,
              unreadCount: unread,
              isArchived: isArchived,
              isFavorite: isFavorite,
              lastMessageAt: lastAt,
            ),
          );
        }

        nextList.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
        _conversations = nextList;
        notifyListeners();
        unawaited(_saveConversationsCache());
      },
      onError: (_) {},
    );
  }

  void _subscribeMessages(String convId) {
    if (!_firebaseReady || _msgSubs.containsKey(convId)) return;
    final myUid = authService.currentUser?.id ?? '';

    _msgSubs[convId] = _db
        .collection('conversations')
        .doc(convId)
        .collection('messages')
        .orderBy('created_at', descending: false)
        .snapshots()
        .listen(
      (snap) {
        final decoded = <MessageModel>[];
        final unreadIncoming = <DocumentReference<Map<String, dynamic>>>[];
        final nowIso = DateTime.now().toUtc().toIso8601String();

        for (final doc in snap.docs) {
          final row = Map<String, dynamic>.from(doc.data());
          row['id'] = doc.id;
          final msg = _decodeRow(row);
          decoded.add(msg);

          if (myUid.isNotEmpty &&
              msg.recipientId == myUid &&
              msg.readAt == null &&
              _activeConvId == convId) {
            unreadIncoming.add(doc.reference);
          } else if (myUid.isNotEmpty &&
              msg.recipientId == myUid &&
              msg.deliveredAt == null) {
            unawaited(
              doc.reference.update({'delivered_at': nowIso}).catchError((_) {}),
            );
            if ((!isAppInForeground || _activeConvId != convId) &&
                settingsService?.isBlocked(msg.senderId) != true &&
                settingsService?.isConversationMuted(convId) != true) {
              final peer = _peerByConv[convId];
              unawaited(
                notificationService?.showMessageNotification(
                      conversationId: convId,
                      senderId: msg.senderId,
                      senderName: peer?.displayName ?? 'HashChat',
                      messageText: msg.listPreviewText,
                    ) ??
                    Future.value(),
              );
            }
          }
        }

        final pendingForConv = _pendingOutbox
            .where((e) => e.convId == convId)
            .map((e) => e.msg)
            .where((pm) => !decoded.any((dm) => dm.id == pm.id || dm.clientMsgId == pm.clientMsgId))
            .toList();
        if (pendingForConv.isNotEmpty) {
          decoded.addAll(pendingForConv);
          decoded.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        }
        _messagesByConv[convId] = decoded;
        final cIdx = _conversations.indexWhere((c) => c.id == convId);
        if (cIdx != -1 && decoded.isNotEmpty) {
          _conversations[cIdx] = _conversations[cIdx].copyWith(
            lastMessage: decoded.last,
            lastMessageAt: decoded.last.createdAt,
            unreadCount:
                _activeConvId == convId ? 0 : _conversations[cIdx].unreadCount,
          );
        }
        notifyListeners();
        unawaited(_saveMessagesCache());

        if (unreadIncoming.isNotEmpty) {
          final batch = _db.batch();
          for (final ref in unreadIncoming) {
            batch.update(ref, {'delivered_at': nowIso, 'read_at': nowIso});
          }
          batch.set(
            _db.collection('conversations').doc(convId),
            {
              'unread_counts': {myUid: 0},
            },
            SetOptions(merge: true),
          );
          unawaited(batch.commit().catchError((_) {}));
        }
      },
      onError: (_) {},
    );
  }

  void _subscribeCallSignals(String myUid) {
    _signalsSub?.cancel();
    _signalsSub = _db
        .collection('call_signals')
        .doc(myUid)
        .collection('events')
        .orderBy('created_at', descending: false)
        .snapshots()
        .listen(
      (snap) {
        for (final change in snap.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final data = change.doc.data();
          if (data == null) continue;
          final payload = Map<String, dynamic>.from(data);
          onCallSignal?.call(payload);
          unawaited(change.doc.reference.delete().catchError((_) {}));
        }
      },
      onError: (_) {},
    );
  }

  void markAppBackgrounded() {}

  Future<void> _savePendingOutbox() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = _pendingOutbox.map((item) {
        return {
          'convId': item.convId,
          'peer': item.peer.toJson(),
          'msg': _encodeMessageRow(item.msg),
        };
      }).toList();
      await prefs.setString(_kOutboxCacheKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<void> _loadPendingOutbox() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kOutboxCacheKey);
      if (raw == null || raw.isEmpty) return;
      final list = jsonDecode(raw) as List;
      _pendingOutbox.clear();
      for (final item in list) {
        final map = Map<String, dynamic>.from(item as Map);
        final convId = map['convId']?.toString() ?? '';
        if (convId.isEmpty) continue;
        final peer = PeerUser.fromJson(
          Map<String, dynamic>.from(map['peer'] as Map),
        );
        final msg = _decodeRow(
          Map<String, dynamic>.from(map['msg'] as Map),
        ).copyWith(isPending: true);
        _pendingOutbox.add((convId: convId, peer: peer, msg: msg));
      }
    } catch (_) {}
  }

  Future<void> retryPendingMessage(String msgId) async {
    final idx = _pendingOutbox.indexWhere((e) => e.msg.id == msgId);
    if (idx == -1) return;
    final item = _pendingOutbox[idx];
    if (!_firebaseReady) return;
    try {
      await _persistMessageToFirestore(item.convId, item.peer, item.msg);
      _pendingOutbox.removeAt(idx);
      unawaited(_savePendingOutbox());
      _upsertMessage(
        item.msg.copyWith(isPending: false, deliveredAt: DateTime.now()),
        item.convId,
        item.peer,
      );
      unawaited(_saveMessagesCache());
    } catch (_) {}
  }

  Future<void> flushPendingOutbox() async {
    if (_pendingOutbox.isEmpty || !_firebaseReady) return;
    final items = List.of(_pendingOutbox);
    var changed = false;
    for (final item in items) {
      try {
        await _persistMessageToFirestore(item.convId, item.peer, item.msg);
        _pendingOutbox.removeWhere((e) => e.msg.id == item.msg.id);
        _upsertMessage(
          item.msg.copyWith(isPending: false, deliveredAt: DateTime.now()),
          item.convId,
          item.peer,
        );
        changed = true;
      } catch (_) {
        // Keep in outbox until next network recovery
      }
    }
    if (changed) {
      unawaited(_savePendingOutbox());
      unawaited(_saveMessagesCache());
      notifyListeners();
    }
  }

  Future<void> onNetworkRestored() async {
    final uid = authService.currentUser?.id;
    if (_firebaseReady && uid != null) {
      _subscribeConversations(uid);
      _subscribeCallSignals(uid);
      if (_activeConvId != null) {
        _subscribeMessages(_activeConvId!);
      }
      await flushPendingOutbox();
    }
  }

  Future<void> onSessionRefreshed() async {
    await onNetworkRestored();
  }

  Future<void> syncOnResume() async {
    await loadConversations();
    await onNetworkRestored();
  }

  Future<void> pollCallSignalsOnce() async {}

  /// Real worldwide exact `@handle` lookup in Cloud Firestore (`handles/{handle}` -> `users/{uid}`).
  Future<List<PeerUser>> searchUsers(String query) async {
    final clean = query.trim().toLowerCase().replaceFirst(RegExp(r'^@+'), '');
    if (clean.isEmpty) return const [];
    final myId = authService.currentUser?.id ?? '';

    if (_firebaseReady) {
      try {
        final handleDoc = await _db.collection('handles').doc(clean).get();
        if (handleDoc.exists && handleDoc.data() != null) {
          final uid = handleDoc.data()!['uid']?.toString() ?? '';
          if (uid.isNotEmpty && uid != myId) {
            final userDoc = await _db.collection('users').doc(uid).get();
            if (userDoc.exists && userDoc.data() != null) {
              final data = Map<String, dynamic>.from(userDoc.data()!);
              data['id'] = uid;
              return [PeerUser.fromJson(data)];
            }
          }
        }
        return const [];
      } catch (_) {
        return const [];
      }
    }

    final seen = <String>{};
    final out = <PeerUser>[];
    for (final peer in _peerByConv.values) {
      if (peer.id == myId || seen.contains(peer.id)) continue;
      if (peer.handle.toLowerCase() == clean) {
        seen.add(peer.id);
        out.add(peer);
      }
    }
    return out;
  }

  Future<ConversationModel> startDirectChat(PeerUser peer) async {
    final me = authService.currentUser;
    final myId = me?.id ?? 'me';
    final convId = deterministicConvId(myId, peer.id);

    final existingIdx = _conversations.indexWhere(
      (c) => c.id == convId || c.peer.id == peer.id,
    );
    if (existingIdx != -1) {
      _conversations[existingIdx] =
          _conversations[existingIdx].copyWith(peer: peer);
      _peerByConv[convId] = peer;
      if (_firebaseReady) _subscribeMessages(convId);
      notifyListeners();
      return _conversations[existingIdx];
    }

    final now = DateTime.now();
    _peerByConv[convId] = peer;
    final created = ConversationModel(
      id: convId,
      peer: peer,
      lastMessageAt: now,
    );
    _conversations = [created, ..._conversations];

    if (_firebaseReady && me != null) {
      final nowIso = now.toUtc().toIso8601String();
      final sortedParticipants = [me.id, peer.id]..sort();
      final convRef = _db.collection('conversations').doc(convId);
      final existingDoc = await convRef.get();
      if (existingDoc.exists) {
        await convRef.set(
          {
            'participant_profiles': {
              me.id: {
                'id': me.id,
                'handle': me.handle,
                'display_name': me.displayName,
                'about': me.about,
                'avatar_color': me.avatarColor,
              },
              peer.id: {
                'id': peer.id,
                'handle': peer.handle,
                'display_name': peer.displayName,
                'about': peer.about,
                'avatar_color': peer.avatarColor,
              },
            },
            'updated_at': nowIso,
          },
          SetOptions(merge: true),
        );
      } else {
        await convRef.set(
          {
            'id': convId,
            'participants': sortedParticipants,
            'participant_profiles': {
              me.id: {
                'id': me.id,
                'handle': me.handle,
                'display_name': me.displayName,
                'about': me.about,
                'avatar_color': me.avatarColor,
              },
              peer.id: {
                'id': peer.id,
                'handle': peer.handle,
                'display_name': peer.displayName,
                'about': peer.about,
                'avatar_color': peer.avatarColor,
              },
            },
            'last_message_at': nowIso,
            'updated_at': nowIso,
          },
          SetOptions(merge: true),
        );
      }
      _subscribeMessages(convId);
      _subscribePeerPresence(convId, peer.id);
    }

    unawaited(_saveConversationsCache());
    notifyListeners();
    return created;
  }

  Future<void> loadConversations() async {
    _loadingChats = true;
    notifyListeners();
    await preloadLocalCaches();
    _loadingChats = false;
    notifyListeners();
  }

  Future<void> toggleArchive(String convId) async {
    final idx = _conversations.indexWhere((c) => c.id == convId);
    if (idx == -1) return;
    final nextVal = !_conversations[idx].isArchived;
    _conversations[idx] = _conversations[idx].copyWith(isArchived: nextVal);
    unawaited(_saveConversationsCache());
    notifyListeners();
    final myUid = authService.currentUser?.id ?? '';
    if (_firebaseReady && myUid.isNotEmpty) {
      unawaited(
        _db.collection('conversations').doc(convId).set(
          {
            'archived_by': {myUid: nextVal},
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          SetOptions(merge: true),
        ).catchError((_) {}),
      );
    }
  }

  Future<void> toggleFavorite(String convId) async {
    final idx = _conversations.indexWhere((c) => c.id == convId);
    if (idx == -1) return;
    final nextVal = !_conversations[idx].isFavorite;
    _conversations[idx] = _conversations[idx].copyWith(isFavorite: nextVal);
    unawaited(_saveConversationsCache());
    notifyListeners();
    final myUid = authService.currentUser?.id ?? '';
    if (_firebaseReady && myUid.isNotEmpty) {
      unawaited(
        _db.collection('conversations').doc(convId).set(
          {
            'favorite_by': {myUid: nextVal},
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          SetOptions(merge: true),
        ).catchError((_) {}),
      );
    }
  }

  Future<void> loadMessages(String convId) async {
    if (_firebaseReady) {
      _subscribeMessages(convId);
    }
    final peer = _peerByConv[convId];
    if (peer != null) {
      await markConversationRead(convId, peer.id);
    }
    notifyListeners();
  }

  Future<void> sendMessage({
    required String convId,
    required PeerUser peer,
    required String text,
    String? replyToId,
  }) async {
    await sendRichMessage(
      convId: convId,
      peer: peer,
      kind: MessageKind.text,
      text: text,
      replyToId: replyToId,
    );
  }

  Future<void> _persistMessageToFirestore(
    String convId,
    PeerUser peer,
    MessageModel msg,
  ) async {
    final me = authService.currentUser;
    if (!_firebaseReady || me == null) return;
    final row = _encodeMessageRow(msg);
    final nowIso = msg.createdAt.toUtc().toIso8601String();
    final sortedParticipants = [me.id, peer.id]..sort();
    final convRef = _db.collection('conversations').doc(convId);
    final convData = <String, dynamic>{
      'id': convId,
      'participants': sortedParticipants,
      'participant_profiles': {
        me.id: {
          'id': me.id,
          'handle': me.handle,
          'display_name': me.displayName,
          'about': me.about,
          'avatar_color': me.avatarColor,
        },
        peer.id: {
          'id': peer.id,
          'handle': peer.handle,
          'display_name': peer.displayName,
          'about': peer.about,
          'avatar_color': peer.avatarColor,
        },
      },
      'last_message': row,
      'last_message_at': nowIso,
      'updated_at': nowIso,
      'unread_counts': {
        peer.id: FieldValue.increment(1),
      },
    };
    final batch = _db.batch();
    batch.set(convRef, convData, SetOptions(merge: true));
    batch.set(convRef.collection('messages').doc(msg.id), row);
    await batch.commit();
  }

  Future<void> sendRichMessage({
    required String convId,
    required PeerUser peer,
    required MessageKind kind,
    String text = '',
    String? mediaUrl,
    String? storagePath,
    String? inlineBase64,
    String? stickerId,
    bool viewOnce = false,
    int durationSeconds = 0,
    String? replyToId,
  }) async {
    final me = authService.currentUser;
    if (me == null) return;

    final body = MessageModel.encodeBody(
      kind: kind,
      text: text.trim(),
      mediaUrl: mediaUrl,
      storagePath: storagePath,
      inlineBase64: inlineBase64,
      stickerId: stickerId,
      viewOnce: viewOnce,
      durationSeconds: durationSeconds,
    );
    if (body.trim().isEmpty) return;

    final clientMsgId = _newUuidV4();
    final now = DateTime.now();

    final msg = MessageModel(
      id: clientMsgId,
      clientMsgId: clientMsgId,
      conversationId: convId,
      senderId: me.id,
      recipientId: peer.id,
      text: text.trim(),
      kind: kind,
      mediaUrl: mediaUrl,
      storagePath: storagePath,
      inlineBase64: inlineBase64,
      stickerId: stickerId,
      viewOnce: viewOnce,
      durationSeconds: durationSeconds,
      replyToId: replyToId,
      createdAt: now,
      deliveredAt: _firebaseReady ? null : now,
      isPending: false,
    );
    _upsertMessage(msg, convId, peer);
    unawaited(_saveMessagesCache());
    try {
      await _persistMessageToFirestore(convId, peer, msg);
      lastSendError = null;
    } catch (e) {
      lastSendError = e.toString();
      debugPrint('HashChat send error ($convId): $e');
      final queued = msg.copyWith(isPending: true);
      _pendingOutbox.add((convId: convId, peer: peer, msg: queued));
      unawaited(_savePendingOutbox());
      _upsertMessage(queued, convId, peer);
    }
  }

  Future<void> consumeViewOnceMessage(String convId, MessageModel msg) async {
    final peer = _peerByConv[convId];
    if (msg.kind == MessageKind.viewOnceConsumed || !msg.viewOnce) return;

    final consumed = msg.copyWith(
      kind: MessageKind.viewOnceConsumed,
      text: 'Opened',
      viewOnce: true,
    );
    if (peer != null) {
      _upsertMessage(consumed, convId, peer);
      unawaited(_saveMessagesCache());
    }
    if (_firebaseReady) {
      unawaited(
        _db
            .collection('conversations')
            .doc(convId)
            .collection('messages')
            .doc(msg.id)
            .update({'body': MessageModel.viewedSentinel}).catchError((_) {}),
      );
      unawaited(mediaService?.deleteRemoteFile(msg.storagePath));
    }
  }

  /// Sends WebRTC call signals (`offer`, `answer`, `ice`, `hangup`, `decline`)
  /// in real time via Cloud Firestore `call_signals/{peerId}/events`.
  Future<void> sendCallSignal(
    String peerId,
    Map<String, dynamic> payload,
  ) async {
    final me = authService.currentUser;
    if (!_firebaseReady || me == null || peerId.isEmpty) return;
    final data = Map<String, dynamic>.from(payload)
      ..['from_uid'] = me.id
      ..['created_at'] = DateTime.now().toUtc().toIso8601String();
    await _db
        .collection('call_signals')
        .doc(peerId)
        .collection('events')
        .add(data);
  }

  MessageModel _latestMsg(String convId, MessageModel fallback) {
    final list = _messagesByConv[convId];
    if (list == null) return fallback;
    final idx = list.indexWhere((m) => m.id == fallback.id);
    return idx != -1 ? list[idx] : fallback;
  }

  Future<void> editMessage(
    String convId,
    MessageModel msg,
    String newText,
  ) async {
    final peer = _peerByConv[convId];
    final clean = newText.trim();
    if (peer == null || clean.isEmpty) return;
    final current = _latestMsg(convId, msg);
    final editedAt = DateTime.now();
    final updated = current.copyWith(text: clean, editedAt: editedAt);
    _upsertMessage(updated, convId, peer);
    unawaited(_saveMessagesCache());
    if (_firebaseReady) {
      await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(current.id)
          .update({
        'body': clean,
        'edited_at': editedAt.toUtc().toIso8601String(),
      });
    }
  }

  Future<void> deleteForEveryone(String convId, MessageModel msg) async {
    final peer = _peerByConv[convId];
    if (peer == null) return;
    final current = _latestMsg(convId, msg);
    _upsertMessage(
      current.copyWith(text: '', deletedForEveryone: true),
      convId,
      peer,
    );
    unawaited(_saveMessagesCache());
    if (_firebaseReady) {
      await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(current.id)
          .update({'body': '', 'deleted_for_everyone': true});
    }
  }

  Future<void> toggleReaction(
    String convId,
    MessageModel msg,
    String emoji,
  ) async {
    final me = authService.currentUser;
    final peer = _peerByConv[convId];
    if (me == null || peer == null) return;

    final current = _latestMsg(convId, msg);
    final next = Map<String, String>.from(current.reactions);
    if (next[me.id] == emoji || emoji.trim().isEmpty) {
      next.remove(me.id);
    } else {
      next[me.id] = emoji;
    }
    _upsertMessage(current.copyWith(reactions: next), convId, peer);
    unawaited(_saveMessagesCache());
    if (_firebaseReady) {
      await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(current.id)
          .update({'reactions': next});
    }
  }

  Future<void> togglePin(String convId, MessageModel msg) async {
    final peer = _peerByConv[convId];
    if (peer == null) return;
    final current = _latestMsg(convId, msg);
    final nextPinned = !current.pinned;
    _upsertMessage(current.copyWith(pinned: nextPinned), convId, peer);
    unawaited(_saveMessagesCache());
    if (_firebaseReady) {
      await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(current.id)
          .update({'pinned': nextPinned});
    }
  }

  Future<void> toggleStar(String convId, MessageModel msg) async {
    final nextStar = !msg.starred;
    final myUid = authService.currentUser?.id ?? '';
    if (nextStar) {
      _starredIds.add(msg.id);
    } else {
      _starredIds.remove(msg.id);
    }
    final list = _messagesByConv[convId];
    if (list != null) {
      final idx = list.indexWhere((m) => m.id == msg.id);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(starred: nextStar);
        notifyListeners();
        unawaited(_saveMessagesCache());
      }
    }
    if (_firebaseReady && myUid.isNotEmpty) {
      unawaited(
        _db
            .collection('conversations')
            .doc(convId)
            .collection('messages')
            .doc(msg.id)
            .set(
          {
            'starred_by': {myUid: nextStar},
          },
          SetOptions(merge: true),
        ).catchError((_) {}),
      );
    }
  }

  Future<List<MessageModel>> loadStarredMessages() async {
    final out = <MessageModel>[];
    for (final list in _messagesByConv.values) {
      for (final msg in list) {
        if (msg.starred || _starredIds.contains(msg.id)) {
          out.add(msg);
        }
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  Future<void> markConversationRead(String convId, String peerId) async {
    final me = authService.currentUser;
    if (me == null) return;
    final now = DateTime.now();
    final nowIso = now.toUtc().toIso8601String();
    final unreadIds = <String>[];

    final list = _messagesByConv[convId];
    if (list != null) {
      for (var i = 0; i < list.length; i++) {
        if (list[i].recipientId == me.id && list[i].readAt == null) {
          unreadIds.add(list[i].id);
          list[i] = list[i].copyWith(
            deliveredAt: list[i].deliveredAt ?? now,
            readAt: now,
          );
        }
      }
    }
    final cIdx = _conversations.indexWhere((c) => c.id == convId);
    if (cIdx != -1) {
      _conversations[cIdx] = _conversations[cIdx].copyWith(unreadCount: 0);
    }
    notifyListeners();

    if (_firebaseReady) {
      try {
        final convRef = _db.collection('conversations').doc(convId);
        final batch = _db.batch();
        for (final id in unreadIds) {
          batch.update(
            convRef.collection('messages').doc(id),
            {'delivered_at': nowIso, 'read_at': nowIso},
          );
        }
        batch.set(
          convRef,
          {
            'unread_counts': {me.id: 0},
          },
          SetOptions(merge: true),
        );
        await batch.commit();
      } catch (_) {}
    }
  }

  Future<void> sendTyping(String convId, String peerId, bool isTyping) async {
    final me = authService.currentUser;
    if (!_firebaseReady || me == null) return;
    try {
      await _db.collection('conversations').doc(convId).set(
        {
          'typing': {me.id: isTyping},
        },
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  MessageModel _decodeRow(Map<String, dynamic> row) {
    final deleted = row['deleted_for_everyone'] == true;
    final id = row['id']?.toString() ?? '';
    final rawBody = row['body']?.toString() ?? '';
    final decodedBody = MessageModel.decodeBody(rawBody, deleted: deleted);

    final myUid = authService.currentUser?.id ?? '';
    final starredMap = row['starred_by'] is Map
        ? Map<String, dynamic>.from(row['starred_by'] as Map)
        : null;
    final isStarredRemotely =
        myUid.isNotEmpty && starredMap != null && starredMap[myUid] == true;
    if (isStarredRemotely) _starredIds.add(id);

    return MessageModel(
      id: id,
      clientMsgId: row['client_msg_id']?.toString() ?? id,
      conversationId: row['conversation_id']?.toString() ?? '',
      senderId: row['sender_id']?.toString() ?? '',
      recipientId: row['recipient_id']?.toString() ?? '',
      text: decodedBody.text,
      kind: decodedBody.kind,
      mediaUrl: decodedBody.mediaUrl,
      storagePath: decodedBody.storagePath,
      inlineBase64: decodedBody.inlineBase64,
      stickerId: decodedBody.stickerId,
      viewOnce: decodedBody.viewOnce,
      durationSeconds: decodedBody.durationSeconds,
      replyToId: row['reply_to_id']?.toString(),
      reactions: MessageModel.parseReactions(row['reactions']),
      pinned: row['pinned'] == true,
      starred: isStarredRemotely || _starredIds.contains(id),
      editedAt: row['edited_at'] != null
          ? DateTime.tryParse(row['edited_at'].toString())?.toLocal()
          : null,
      deletedForEveryone: deleted,
      deliveredAt: row['delivered_at'] != null
          ? DateTime.tryParse(row['delivered_at'].toString())?.toLocal()
          : null,
      readAt: row['read_at'] != null
          ? DateTime.tryParse(row['read_at'].toString())?.toLocal()
          : null,
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '')?.toLocal() ??
              DateTime.now(),
      isSilent: decodedBody.isSilent,
      isForwarded: decodedBody.isForwarded,
      transcript: decodedBody.transcript,
      metadata: decodedBody.metadata,
    );
  }

  bool _upsertMessage(
    MessageModel msg,
    String convId,
    PeerUser peer, {
    bool notify = true,
  }) {
    if (msg.text.startsWith(callSignalPrefix)) return false;
    _peerByConv[convId] = peer;
    final list = _messagesByConv.putIfAbsent(convId, () => []);
    final idx = list.indexWhere(
      (m) => m.id == msg.id || m.clientMsgId == msg.clientMsgId,
    );
    final isBrandNewIncoming =
        idx == -1 && msg.senderId != authService.currentUser?.id;
    final isUnreadIncoming = isBrandNewIncoming && _activeConvId != convId;

    if (idx != -1) {
      list[idx] = msg;
    } else {
      list.add(msg);
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }

    final cIdx = _conversations.indexWhere((c) => c.id == convId);
    if (cIdx != -1) {
      final cur = _conversations[cIdx];
      _conversations[cIdx] = cur.copyWith(
        lastMessage: list.isNotEmpty ? list.last : msg,
        lastMessageAt: msg.createdAt.isAfter(cur.lastMessageAt)
            ? msg.createdAt
            : cur.lastMessageAt,
        unreadCount: isUnreadIncoming ? cur.unreadCount + 1 : cur.unreadCount,
      );
    } else {
      _conversations = [
        ConversationModel(
          id: convId,
          peer: peer,
          lastMessage: msg,
          unreadCount: isUnreadIncoming ? 1 : 0,
          lastMessageAt: msg.createdAt,
        ),
        ..._conversations,
      ];
    }
    _conversations.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
    if (notify) {
      unawaited(_saveConversationsCache());
      notifyListeners();
    }
    return true;
  }

  Map<String, dynamic> _encodeMessageRow(MessageModel m) => {
        'id': m.id,
        'client_msg_id': m.clientMsgId,
        'conversation_id': m.conversationId,
        'sender_id': m.senderId,
        'recipient_id': m.recipientId,
        'body': MessageModel.encodeBody(
          kind: m.kind,
          text: m.text,
          mediaUrl: m.mediaUrl,
          storagePath: m.storagePath,
          inlineBase64: m.inlineBase64,
          stickerId: m.stickerId,
          viewOnce: m.viewOnce,
          durationSeconds: m.durationSeconds,
          isSilent: m.isSilent,
          isForwarded: m.isForwarded,
          transcript: m.transcript,
          metadata: m.metadata,
        ),
        'reply_to_id': m.replyToId,
        'reactions': m.reactions,
        'pinned': m.pinned,
        'edited_at': m.editedAt?.toUtc().toIso8601String(),
        'deleted_for_everyone': m.deletedForEveryone,
        'delivered_at': m.deliveredAt?.toUtc().toIso8601String(),
        'read_at': m.readAt?.toUtc().toIso8601String(),
        'created_at': m.createdAt.toUtc().toIso8601String(),
      };

  Future<void> _saveConversationsCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = _conversations.map((c) {
        return {
          'id': c.id,
          'peer': c.peer.toJson(),
          'lastMessage':
              c.lastMessage != null ? _encodeMessageRow(c.lastMessage!) : null,
          'unreadCount': c.unreadCount,
          'isArchived': c.isArchived,
          'isFavorite': c.isFavorite,
          'lastMessageAt': c.lastMessageAt.toUtc().toIso8601String(),
        };
      }).toList();
      await prefs.setString(_kConvCacheKey, jsonEncode(encoded));
    } catch (_) {}
  }

  Future<void> _loadConversationsCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kConvCacheKey);
      if (raw == null || raw.isEmpty) return;
      final list = jsonDecode(raw) as List;
      final loaded = <ConversationModel>[];
      for (final item in list) {
        final map = Map<String, dynamic>.from(item as Map);
        final peer = PeerUser.fromJson(
          Map<String, dynamic>.from(map['peer'] as Map),
        );
        final convId = map['id']?.toString() ?? '';
        if (convId.isEmpty) continue;
        _peerByConv[convId] = peer;
        final rawLast = map['lastMessage'];
        loaded.add(
          ConversationModel(
            id: convId,
            peer: peer,
            lastMessage: rawLast is Map
                ? _decodeRow(Map<String, dynamic>.from(rawLast))
                : null,
            unreadCount: (map['unreadCount'] as num?)?.toInt() ?? 0,
            isArchived: map['isArchived'] == true,
            isFavorite: map['isFavorite'] == true,
            lastMessageAt:
                DateTime.tryParse(map['lastMessageAt']?.toString() ?? '')
                        ?.toLocal() ??
                    DateTime.now(),
          ),
        );
      }
      loaded.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
      _conversations = loaded;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveMessagesCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final out = <String, dynamic>{};
      for (final entry in _messagesByConv.entries) {
        final tail = entry.value.length > 80
            ? entry.value.sublist(entry.value.length - 80)
            : entry.value;
        out[entry.key] = tail.map(_encodeMessageRow).toList();
      }
      await prefs.setString(_kMsgCacheKey, jsonEncode(out));
    } catch (_) {}
  }

  Future<void> _loadMessagesCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kMsgCacheKey);
      if (raw == null || raw.isEmpty) return;
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      for (final entry in map.entries) {
        if (entry.value is! List) continue;
        _messagesByConv[entry.key] = (entry.value as List)
            .map((e) => _decodeRow(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      notifyListeners();
    } catch (_) {}
  }

  List<MessageModel> mediaMessagesFor(String convId) =>
      messagesFor(convId).where((m) => m.isMedia && !m.deletedForEveryone).toList();

  Future<void> markAllConversationsRead() async {
    for (final c in _conversations) {
      if (c.unreadCount > 0) {
        await markConversationRead(c.id, c.peer.id);
      }
    }
  }

  Future<MessageModel> sendFeatureMessage({
    required String convId,
    required PeerUser peer,
    required MessageKind kind,
    required String text,
    Map<String, dynamic> metadata = const {},
    int durationSeconds = 0,
    bool isSilent = false,
    bool isForwarded = false,
    DateTime? scheduledFor,
    String? replyToId,
  }) async {
    final me = authService.currentUser;
    if (me == null) throw StateError('Please sign in first.');
    final now = DateTime.now();
    final id = _newUuidV4();
    final msg = MessageModel(
      id: id,
      clientMsgId: id,
      conversationId: convId,
      senderId: me.id,
      recipientId: peer.id,
      text: text,
      kind: kind,
      durationSeconds: durationSeconds,
      replyToId: replyToId,
      createdAt: scheduledFor ?? now,
      deliveredAt: _firebaseReady ? null : now,
      isSilent: isSilent,
      isForwarded: isForwarded,
      scheduledFor: scheduledFor,
      metadata: metadata,
    );
    _upsertMessage(msg, convId, peer);
    _draftsByConv.remove(convId);
    unawaited(_saveMessagesCache());
    unawaited(_saveConversationsCache());
    await _persistMessageToFirestore(convId, peer, msg);
    return msg;
  }

  Future<void> votePoll(
    String convId,
    MessageModel msg,
    int optionIndex,
  ) async {
    final meId = authService.currentUser?.id ?? 'me';
    final meta = Map<String, dynamic>.from(msg.metadata);
    final rawVotes = meta['votes'] is Map
        ? Map<String, dynamic>.from(meta['votes'] as Map)
        : <String, dynamic>{};
    rawVotes[meId] = optionIndex;
    meta['votes'] = rawVotes;
    final updated = msg.copyWith(metadata: meta);
    final list = List<MessageModel>.from(_messagesByConv[convId] ?? const []);
    final idx = list.indexWhere((m) => m.id == msg.id);
    if (idx >= 0) {
      list[idx] = updated;
      _messagesByConv[convId] = list;
      notifyListeners();
      unawaited(_saveMessagesCache());
    }
    if (_firebaseReady) {
      await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(msg.id)
          .update({'body': _encodeMessageRow(updated)['body']});
    }
  }

  Future<void> transcribeVoiceNote(
    String convId,
    MessageModel msg,
    String transcript,
  ) async {
    final updated = msg.copyWith(transcript: transcript);
    final list = List<MessageModel>.from(_messagesByConv[convId] ?? const []);
    final idx = list.indexWhere((m) => m.id == msg.id);
    if (idx >= 0) {
      list[idx] = updated;
      _messagesByConv[convId] = list;
      notifyListeners();
      unawaited(_saveMessagesCache());
    }
    if (_firebaseReady) {
      await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(msg.id)
          .update({'body': _encodeMessageRow(updated)['body']});
    }
  }

  Future<void> forwardMessages({
    required List<MessageModel> messages,
    required String targetConvId,
    required PeerUser targetPeer,
  }) async {
    for (final m in messages) {
      await sendFeatureMessage(
        convId: targetConvId,
        peer: targetPeer,
        kind: m.kind,
        text: m.text,
        metadata: m.metadata,
        durationSeconds: m.durationSeconds,
        isForwarded: true,
      );
    }
  }

  Future<void> deleteMultipleMessages(
    String convId,
    List<MessageModel> msgs,
  ) async {
    for (final m in msgs) {
      await deleteForEveryone(convId, m);
    }
  }

  Future<void> clearConversationMessages(String convId) async {
    _messagesByConv[convId] = [];
    final idx = _conversations.indexWhere((c) => c.id == convId);
    if (idx != -1) {
      _conversations[idx] = _conversations[idx].copyWith(unreadCount: 0);
    }
    notifyListeners();
    unawaited(_saveMessagesCache());
    unawaited(_saveConversationsCache());
  }

  String exportConversationText(String convId) {
    final peer = _peerByConv[convId];
    final msgs = messagesFor(convId);
    final buf = StringBuffer()
      ..writeln('HashChat Export — ${peer?.displayName ?? convId}')
      ..writeln('Exported: ${DateTime.now().toIso8601String()}')
      ..writeln('---');
    for (final m in msgs) {
      final who = m.senderId == authService.currentUser?.id
          ? 'You'
          : (peer?.displayName ?? 'Peer');
      buf.writeln('[${m.createdAt.toIso8601String()}] $who: ${m.listPreviewText}');
    }
    return buf.toString();
  }

  @visibleForTesting
  void debugUpsertMessageForTest(
    MessageModel msg,
    String convId,
    PeerUser peer,
  ) =>
      _upsertMessage(msg, convId, peer);

  Future<void> clearMemory() async {
    _convsSub?.cancel();
    _convsSub = null;
    _signalsSub?.cancel();
    _signalsSub = null;
    for (final s in _msgSubs.values) {
      s.cancel();
    }
    _msgSubs.clear();
    for (final s in _peerSubs.values) {
      s.cancel();
    }
    _peerSubs.clear();
    _conversations = [];
    _messagesByConv.clear();
    _peerByConv.clear();
    _typingByConv.clear();
    _draftsByConv.clear();
    _pendingOutbox.clear();
    _starredIds.clear();
    _activeConvId = null;
    if (usePersistentStorage) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_kMsgCacheKey);
        await prefs.remove(_kConvCacheKey);
        await prefs.remove(_kOutboxCacheKey);
      } catch (_) {}
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _convsSub?.cancel();
    _signalsSub?.cancel();
    for (final s in _msgSubs.values) {
      s.cancel();
    }
    for (final s in _peerSubs.values) {
      s.cancel();
    }
    super.dispose();
  }
}
