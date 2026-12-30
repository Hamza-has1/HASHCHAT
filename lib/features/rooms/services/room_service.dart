import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hashchat_supabase/features/auth/services/auth_service.dart';
import 'package:hashchat_supabase/features/rooms/models/room_model.dart';

/// Real-time Cloud Firestore Groups, Communities, Channels & Event Broadcast service.
class RoomService extends ChangeNotifier {
  RoomService({
    required this.authService,
    this.usePersistentStorage = true,
    this.useFirebase = true,
  });

  final AuthService authService;
  final bool usePersistentStorage;
  final bool useFirebase;

  static const _kRoomsCacheKey = 'hc_rooms_cache_v2';
  static const _kRoomMsgsCacheKey = 'hc_room_msgs_cache_v2';

  List<RoomModel> _rooms = [];
  final Map<String, List<RoomMessageModel>> _messagesByRoom = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _myRoomsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _publicRoomsSub;
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _roomMsgSubs = {};
  final Map<String, RoomModel> _myRoomsMap = {};
  final Map<String, RoomModel> _publicRoomsMap = {};

  bool get _firebaseReady => useFirebase && Firebase.apps.isNotEmpty;

  List<RoomModel> get rooms => _rooms;
  List<RoomModel> get groups =>
      _rooms.where((r) => r.kind == RoomKind.group).toList();
  List<RoomModel> get communities =>
      _rooms.where((r) => r.kind == RoomKind.community).toList();
  List<RoomModel> get channels =>
      _rooms.where((r) => r.kind == RoomKind.channel).toList();
  List<RoomModel> get broadcasts =>
      _rooms.where((r) => r.kind == RoomKind.broadcast).toList();

  List<RoomMessageModel> messagesFor(String roomId) =>
      _messagesByRoom[roomId] ?? const [];

  List<RoomModel> groupsInCommonWith(String peerId) =>
      groups.where((g) => g.memberIds.contains(peerId)).toList();

  Future<void> initialize() async {
    await _loadCache();
    _subscribeRooms();
  }

  void _mergeRooms() {
    final combined = <String, RoomModel>{
      ..._publicRoomsMap,
      ..._myRoomsMap,
    };
    _rooms = combined.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    notifyListeners();
    unawaited(_saveCache());
  }

  void _subscribeRooms() {
    final me = authService.currentUser;
    if (!_firebaseReady || me == null) return;
    final db = FirebaseFirestore.instance;

    _myRoomsSub?.cancel();
    _myRoomsSub = db
        .collection('rooms')
        .where('member_ids', arrayContains: me.id)
        .snapshots()
        .listen(
      (snap) {
        _myRoomsMap.clear();
        for (final doc in snap.docs) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          _myRoomsMap[doc.id] = RoomModel.fromJson(data);
        }
        _mergeRooms();
      },
      onError: (_) {},
    );

    _publicRoomsSub?.cancel();
    _publicRoomsSub = db
        .collection('rooms')
        .where('is_public', isEqualTo: true)
        .snapshots()
        .listen(
      (snap) {
        _publicRoomsMap.clear();
        for (final doc in snap.docs) {
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          _publicRoomsMap[doc.id] = RoomModel.fromJson(data);
        }
        _mergeRooms();
      },
      onError: (_) {},
    );
  }

  Future<void> reconnectRealtime({bool force = false}) async {
    if (force || _myRoomsSub == null) {
      _subscribeRooms();
    }
  }

  Future<void> _loadCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final rRaw = prefs.getString(_kRoomsCacheKey);
      if (rRaw != null && rRaw.isNotEmpty) {
        final list = jsonDecode(rRaw) as List;
        _rooms = list
            .map(
              (e) => RoomModel.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList();
      }
      final mRaw = prefs.getString(_kRoomMsgsCacheKey);
      if (mRaw != null && mRaw.isNotEmpty) {
        final map = Map<String, dynamic>.from(jsonDecode(mRaw) as Map);
        _messagesByRoom.clear();
        for (final entry in map.entries) {
          if (entry.value is List) {
            _messagesByRoom[entry.key] = (entry.value as List)
                .map(
                  (e) => RoomMessageModel.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList();
          }
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kRoomsCacheKey,
        jsonEncode(_rooms.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        _kRoomMsgsCacheKey,
        jsonEncode(
          _messagesByRoom.map(
            (k, v) => MapEntry(k, v.map((m) => m.toJson()).toList()),
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> refreshRooms() async {
    if (_firebaseReady && authService.currentUser != null) {
      _subscribeRooms();
    }
    notifyListeners();
  }

  Future<void> loadRoomMessages(String roomId) async {
    if (_firebaseReady && authService.currentUser != null) {
      if (!_roomMsgSubs.containsKey(roomId)) {
        _roomMsgSubs[roomId] = FirebaseFirestore.instance
            .collection('rooms')
            .doc(roomId)
            .collection('messages')
            .orderBy('created_at', descending: false)
            .snapshots()
            .listen(
          (snap) {
            _messagesByRoom[roomId] = snap.docs.map((doc) {
              final data = Map<String, dynamic>.from(doc.data());
              data['id'] = doc.id;
              return RoomMessageModel.fromJson(data);
            }).toList();
            notifyListeners();
            unawaited(_saveCache());
          },
          onError: (_) {},
        );
      }
    }
    notifyListeners();
  }

  Future<RoomModel> createRoom({
    required RoomKind kind,
    required String title,
    String description = '',
    List<String> memberIds = const [],
    String? parentCommunityId,
  }) async {
    final me = authService.currentUser;
    if (me == null) throw StateError('Sign in required');

    final uniqueMembers = <String>{me.id, ...memberIds}.toList();
    final now = DateTime.now().toUtc();
    final roomId = 'room_${now.microsecondsSinceEpoch}';
    final created = RoomModel(
      id: roomId,
      kind: kind,
      title: title.trim(),
      description: description.trim(),
      ownerId: me.id,
      parentCommunityId: parentCommunityId,
      inviteCode: now.millisecondsSinceEpoch.toRadixString(36),
      isPublic: kind == RoomKind.channel,
      avatarColor: '#4E1380',
      memberIds: uniqueMembers,
      createdAt: now,
    );

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomId)
          .set(created.toJson());
    }

    _rooms = [created, ..._rooms.where((r) => r.id != created.id)];
    notifyListeners();
    await _saveCache();
    return created;
  }

  RoomModel? roomById(String roomId) {
    for (final r in _rooms) {
      if (r.id == roomId) return r;
    }
    return null;
  }

  Future<void> joinPublicRoom(String roomId) async {
    final me = authService.currentUser;
    if (me == null) return;
    final idx = _rooms.indexWhere((r) => r.id == roomId);
    if (idx == -1) return;
    final current = _rooms[idx];
    if (current.memberIds.contains(me.id)) return;
    final nextMembers = [...current.memberIds, me.id];
    if (_firebaseReady) {
      await FirebaseFirestore.instance.collection('rooms').doc(roomId).update({
        'member_ids': nextMembers,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
    _rooms[idx] = current.copyWith(memberIds: nextMembers);
    notifyListeners();
    await _saveCache();
  }

  Future<void> sendRoomMessage({
    required String roomId,
    required String body,
    DateTime? eventAt,
  }) async {
    final me = authService.currentUser;
    if (me == null || body.trim().isEmpty) return;

    final currentRoom = roomById(roomId);
    if (currentRoom != null &&
        currentRoom.isPublic &&
        !currentRoom.memberIds.contains(me.id)) {
      await joinPublicRoom(roomId);
    }

    final now = DateTime.now().toUtc();
    final msgId = 'rm_${now.microsecondsSinceEpoch}';
    final msg = RoomMessageModel(
      id: msgId,
      roomId: roomId,
      senderId: me.id,
      senderName: me.displayName,
      body: body.trim(),
      eventAt: eventAt,
      createdAt: now,
    );

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomId)
          .collection('messages')
          .doc(msgId)
          .set(msg.toJson());
      if (currentRoom != null && currentRoom.ownerId == me.id) {
        unawaited(
          FirebaseFirestore.instance.collection('rooms').doc(roomId).update({
            'last_message': body.trim(),
            'last_message_at': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
          }).catchError((_) {}),
        );
      }
    }

    final list = List<RoomMessageModel>.from(_messagesByRoom[roomId] ?? const []);
    if (!list.any((m) => m.id == msg.id)) {
      list.add(msg);
      _messagesByRoom[roomId] = list;
    }
    notifyListeners();
    await _saveCache();
  }

  void clearMemory() {
    _myRoomsSub?.cancel();
    _myRoomsSub = null;
    _publicRoomsSub?.cancel();
    _publicRoomsSub = null;
    for (final sub in _roomMsgSubs.values) {
      sub.cancel();
    }
    _roomMsgSubs.clear();
    _myRoomsMap.clear();
    _publicRoomsMap.clear();
    _rooms = [];
    _messagesByRoom.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _myRoomsSub?.cancel();
    _publicRoomsSub?.cancel();
    for (final sub in _roomMsgSubs.values) {
      sub.cancel();
    }
    super.dispose();
  }
}
