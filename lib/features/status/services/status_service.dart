import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hashchat_supabase/features/auth/services/auth_service.dart';
import 'package:hashchat_supabase/features/chat/services/media_service.dart';
import 'package:hashchat_supabase/features/status/models/status_model.dart';

/// Real-time Cloud Firestore 24-hour disappearing Status service.
class StatusService extends ChangeNotifier {
  StatusService({
    required this.authService,
    this.mediaService,
    this.usePersistentStorage = true,
    this.useFirebase = true,
  });

  final AuthService authService;
  final MediaService? mediaService;
  final bool usePersistentStorage;
  final bool useFirebase;

  static const String _kLocalStatusesKey = 'hc_statuses_cache_v2';
  static const String _kViewedIdsKey = 'hc_status_viewed_ids_v2';

  List<StatusModel> _statuses = [];
  final Set<String> _viewedIds = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _statusSub;
  Timer? _expiryTimer;
  bool _loading = false;

  bool get _firebaseReady => useFirebase && Firebase.apps.isNotEmpty;

  List<StatusModel> get activeStatuses {
    purgeLocalExpired();
    return _statuses;
  }

  bool get isLoading => _loading;

  List<StatusModel> myStatuses(String myId) =>
      activeStatuses.where((s) => s.userId == myId).toList();

  Map<String, List<StatusModel>> peerStatusGroups(String myId) {
    final map = <String, List<StatusModel>>{};
    for (final s in activeStatuses) {
      if (s.userId == myId) continue;
      map.putIfAbsent(s.userId, () => []).add(s);
    }
    return map;
  }

  Future<void> initialize() async {
    await _loadLocalCache();
    _expiryTimer?.cancel();
    _expiryTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => purgeLocalExpired(notify: true),
    );
    _subscribeRealtime();
    await refreshStatuses();
  }

  void _subscribeRealtime() {
    if (!_firebaseReady || authService.currentUser == null) return;
    _statusSub?.cancel();
    _statusSub = FirebaseFirestore.instance
        .collection('statuses')
        .snapshots()
        .listen(
      (snap) {
        final items = snap.docs
            .map((doc) {
              final data = Map<String, dynamic>.from(doc.data());
              data['id'] = doc.id;
              return StatusModel.fromJson(
                data,
                viewedByMe: _viewedIds.contains(doc.id),
              );
            })
            .where((s) => !s.isExpired)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _statuses = items;
        notifyListeners();
        unawaited(_saveLocalCache());
      },
      onError: (_) {},
    );
  }

  Future<void> reconnectRealtime({bool force = false}) async {
    if (force || _statusSub == null) {
      _subscribeRealtime();
    }
  }

  void purgeLocalExpired({bool notify = false}) {
    final before = _statuses.length;
    _statuses = _statuses.where((s) => !s.isExpired).toList();
    if (_statuses.length != before) {
      unawaited(_saveLocalCache());
      if (notify) notifyListeners();
    }
  }

  Future<void> _loadLocalCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final viewed = prefs.getStringList(_kViewedIdsKey) ?? const [];
      _viewedIds
        ..clear()
        ..addAll(viewed);

      final raw = prefs.getString(_kLocalStatusesKey);
      if (raw != null && raw.isNotEmpty) {
        final list = jsonDecode(raw) as List;
        _statuses = list
            .map(
              (e) => StatusModel.fromJson(
                Map<String, dynamic>.from(e as Map),
                viewedByMe: _viewedIds.contains((e['id'] ?? '').toString()),
              ),
            )
            .where((s) => !s.isExpired)
            .toList();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveLocalCache() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kLocalStatusesKey,
        jsonEncode(_statuses.map((s) => s.toJson()).toList()),
      );
      await prefs.setStringList(_kViewedIdsKey, _viewedIds.toList());
    } catch (_) {}
  }

  Future<void> refreshStatuses() async {
    _loading = true;
    notifyListeners();
    try {
      if (_firebaseReady && authService.currentUser != null) {
        final snap =
            await FirebaseFirestore.instance.collection('statuses').get();
        _statuses = snap.docs
            .map((doc) {
              final data = Map<String, dynamic>.from(doc.data());
              data['id'] = doc.id;
              return StatusModel.fromJson(
                data,
                viewedByMe: _viewedIds.contains(doc.id),
              );
            })
            .where((s) => !s.isExpired)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } else {
        purgeLocalExpired(notify: false);
      }
    } catch (_) {
      purgeLocalExpired(notify: false);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> postStatus({
    required StatusMediaKind kind,
    String caption = '',
    File? mediaFile,
    String backgroundHex = '#4E1380',
    String privacyMode = 'everyone',
  }) async {
    final me = authService.currentUser;
    if (me == null) throw StateError('Please sign in first.');

    final now = DateTime.now().toUtc();
    final expiresAt = now.add(const Duration(hours: 24));
    final statusId = 'st_${me.id}_${now.microsecondsSinceEpoch}';
    String? inlineBase64;
    String? storagePath;

    if (mediaFile != null) {
      final bytes = await mediaFile.readAsBytes();
      if (mediaService != null) {
        final ext = kind == StatusMediaKind.video ? 'mp4' : 'jpg';
        final uploaded = await mediaService!.uploadBytes(
          bytes: bytes,
          folder: 'statuses/${me.id}',
          ext: ext,
          contentType: kind == StatusMediaKind.video ? 'video/mp4' : 'image/jpeg',
          cacheKey: statusId,
        );
        storagePath = uploaded.storagePath;
        inlineBase64 = uploaded.inlineBase64;
      } else if (bytes.length <= 650 * 1024) {
        inlineBase64 = base64Encode(bytes);
      }
    }

    final created = StatusModel(
      id: statusId,
      userId: me.id,
      ownerName: me.displayName,
      ownerHandle: me.handle,
      ownerColorHex: me.avatarColor,
      mediaKind: kind,
      caption: caption.trim(),
      storagePath: storagePath,
      inlineBase64: inlineBase64,
      localPath: kIsWeb ? null : mediaFile?.path,
      backgroundHex: backgroundHex,
      privacyMode: privacyMode,
      createdAt: now,
      expiresAt: expiresAt,
      viewedByMe: true,
    );

    if (_firebaseReady) {
      await FirebaseFirestore.instance
          .collection('statuses')
          .doc(statusId)
          .set(created.toJson());
    }

    _statuses = [
      created,
      ..._statuses.where((s) => !s.isExpired && s.id != created.id),
    ];
    notifyListeners();
    await _saveLocalCache();
  }

  Future<void> markViewed(StatusModel status) async {
    final myUid = authService.currentUser?.id ?? '';
    final alreadyLocal = _viewedIds.contains(status.id);
    _viewedIds.add(status.id);

    final isOtherOwner = myUid.isNotEmpty && status.userId != myUid;
    final nextViewers = isOtherOwner && !status.viewerIds.contains(myUid)
        ? [...status.viewerIds, myUid]
        : status.viewerIds;
    final nextCount =
        nextViewers.length > status.viewerCount ? nextViewers.length : status.viewerCount;

    if (!alreadyLocal || (isOtherOwner && !status.viewerIds.contains(myUid))) {
      _statuses = _statuses
          .map(
            (s) => s.id == status.id
                ? s.copyWith(
                    viewedByMe: true,
                    viewerIds: nextViewers,
                    viewerCount: nextCount,
                  )
                : s,
          )
          .toList();
      notifyListeners();
      await _saveLocalCache();
    }

    if (_firebaseReady && isOtherOwner && !status.viewerIds.contains(myUid)) {
      try {
        await FirebaseFirestore.instance
            .collection('statuses')
            .doc(status.id)
            .update({
          'viewer_ids': nextViewers,
          'viewer_count': nextViewers.length,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (_) {}
    }
  }

  Future<void> reactToStatus(StatusModel status, String emoji) async {
    final myUid = authService.currentUser?.id ?? '';
    if (myUid.isEmpty) return;
    final nextReactions = Map<String, String>.from(status.reactions);
    if (nextReactions[myUid] == emoji) {
      nextReactions.remove(myUid);
    } else {
      nextReactions[myUid] = emoji;
    }
    _statuses = _statuses
        .map(
          (s) => s.id == status.id ? s.copyWith(reactions: nextReactions) : s,
        )
        .toList();
    notifyListeners();
    await _saveLocalCache();
    if (_firebaseReady) {
      try {
        await FirebaseFirestore.instance
            .collection('statuses')
            .doc(status.id)
            .update({
          'reactions': nextReactions,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (_) {}
    }
  }

  Future<void> deleteStatus(StatusModel status) async {
    if (_firebaseReady) {
      try {
        await FirebaseFirestore.instance
            .collection('statuses')
            .doc(status.id)
            .delete();
        await mediaService?.deleteRemoteFile(status.storagePath);
      } catch (_) {}
    }
    _statuses = _statuses.where((s) => s.id != status.id).toList();
    notifyListeners();
    await _saveLocalCache();
  }

  Future<Uint8List?> loadStatusBytes(StatusModel status) async {
    if (!kIsWeb && status.localPath != null && status.localPath!.isNotEmpty) {
      final f = File(status.localPath!);
      if (await f.exists()) return f.readAsBytes();
    }
    if (status.inlineBase64 != null && status.inlineBase64!.isNotEmpty) {
      return base64Decode(status.inlineBase64!);
    }
    return null;
  }

  void clearMemory() {
    _statusSub?.cancel();
    _statusSub = null;
    _expiryTimer?.cancel();
    _statuses = [];
    _viewedIds.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _expiryTimer?.cancel();
    super.dispose();
  }
}
