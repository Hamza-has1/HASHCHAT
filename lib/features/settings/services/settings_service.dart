import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hashchat_supabase/core/theme/theme_controller.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/settings/models/app_settings_model.dart';

class ConversationPrefModel {
  const ConversationPrefModel({
    this.disappearingSeconds = 0,
    this.mediaVisibility = true,
    this.isLocked = false,
    this.isRestricted = false,
    this.transcribeVoice = false,
    this.customTone = 'Default Alert',
    this.muteLabel = 'Off',
    this.chatLists = const [],
  });

  final int disappearingSeconds;
  final bool mediaVisibility;
  final bool isLocked;
  final bool isRestricted;
  final bool transcribeVoice;
  final String customTone;
  final String muteLabel;
  final List<String> chatLists;

  ConversationPrefModel copyWith({
    int? disappearingSeconds,
    bool? mediaVisibility,
    bool? isLocked,
    bool? isRestricted,
    bool? transcribeVoice,
    String? customTone,
    String? muteLabel,
    List<String>? chatLists,
  }) {
    return ConversationPrefModel(
      disappearingSeconds: disappearingSeconds ?? this.disappearingSeconds,
      mediaVisibility: mediaVisibility ?? this.mediaVisibility,
      isLocked: isLocked ?? this.isLocked,
      isRestricted: isRestricted ?? this.isRestricted,
      transcribeVoice: transcribeVoice ?? this.transcribeVoice,
      customTone: customTone ?? this.customTone,
      muteLabel: muteLabel ?? this.muteLabel,
      chatLists: chatLists ?? this.chatLists,
    );
  }

  Map<String, dynamic> toJson() => {
        'disappearingSeconds': disappearingSeconds,
        'mediaVisibility': mediaVisibility,
        'isLocked': isLocked,
        'isRestricted': isRestricted,
        'transcribeVoice': transcribeVoice,
        'customTone': customTone,
        'muteLabel': muteLabel,
        'chatLists': chatLists,
      };

  factory ConversationPrefModel.fromJson(Map<String, dynamic> json) {
    final listsRaw = json['chatLists'] ?? json['chat_lists'];
    return ConversationPrefModel(
      disappearingSeconds: (json['disappearingSeconds'] as num?)?.toInt() ??
          (json['disappearing_seconds'] as num?)?.toInt() ??
          0,
      mediaVisibility:
          (json['mediaVisibility'] ?? json['media_visibility']) != false,
      isLocked: (json['isLocked'] ?? json['is_locked']) == true,
      isRestricted: (json['isRestricted'] ?? json['is_restricted']) == true,
      transcribeVoice:
          (json['transcribeVoice'] ?? json['transcribe_voice']) == true,
      customTone:
          (json['customTone'] ?? json['custom_tone'])?.toString() ?? 'Default Alert',
      muteLabel: json['muteLabel']?.toString() ?? 'Off',
      chatLists: listsRaw is List
          ? listsRaw.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

class LinkedDeviceModel {
  const LinkedDeviceModel({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.lastActiveAt,
  });

  final String id;
  final String deviceName;
  final String platform;
  final DateTime lastActiveAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'deviceName': deviceName,
        'platform': platform,
        'lastActiveAt': lastActiveAt.toIso8601String(),
      };

  factory LinkedDeviceModel.fromJson(Map<String, dynamic> json) {
    return LinkedDeviceModel(
      id: json['id']?.toString() ?? '',
      deviceName:
          (json['deviceName'] ?? json['device_name'])?.toString() ?? 'Linked Browser',
      platform: json['platform']?.toString() ?? 'Web / Companion',
      lastActiveAt: DateTime.tryParse(
            (json['lastActiveAt'] ?? json['last_active_at'])?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }
}

class SettingsService extends ChangeNotifier {
  SettingsService({
    required this.themeController,
    this.useFirebase = true,
  });

  final ThemeController themeController;
  final bool useFirebase;

  bool get _firebaseReady => useFirebase && Firebase.apps.isNotEmpty;

  static const _kMutedConvsKey = 'hc_muted_conversations';
  static const _kExtSettingsKey = 'hc_extended_settings_v3';
  static const _kConvPrefsKey = 'hc_conv_prefs_v3';
  static const _kSavedContactsKey = 'hc_saved_contacts_v3';
  static const _kLinkedDevicesKey = 'hc_linked_devices_v3';
  static const _kContactNicknamesKey = 'hc_contact_nicknames_v1';
  static const _kBlockedUsersKey = 'hc_blocked_users_v1';

  AppSettingsModel _settings = const AppSettingsModel();
  List<PeerUser> _blockedUsers = const [];
  final Set<String> _mutedConversations = {};
  final Set<String> _savedContactIds = {};
  final Map<String, String> _contactNicknames = {};
  final Map<String, ConversationPrefModel> _convPrefs = {};
  List<LinkedDeviceModel> _linkedDevices = const [];

  AppSettingsModel get settings => _settings;
  List<PeerUser> get blockedUsers => _blockedUsers;
  Set<String> get savedContactIds => Set.unmodifiable(_savedContactIds);
  List<LinkedDeviceModel> get linkedDevices => _linkedDevices;

  static String profileShareUrl(String handle) {
    final clean = handle.trim().replaceAll('@', '').toLowerCase();
    return 'hashchat://u/@$clean';
  }

  static String profileDeepLink(String handle) {
    final clean = handle.trim().replaceAll('@', '').toLowerCase();
    return 'hashchat://u/@$clean';
  }

  /// Extracts a clean lowercase @handle from a pasted URL, deep link, QR payload, or raw @handle.
  static String? parseHandleFromInput(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    if (text.startsWith('HC_PAIR:')) return null;

    final uri = Uri.tryParse(text);
    if (uri != null &&
        (uri.scheme == 'hashchat' ||
            uri.scheme == 'https' ||
            uri.scheme == 'http')) {
      final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
      if (segments.isNotEmpty) {
        final candidate = segments.last.replaceAll('@', '').toLowerCase();
        if (RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(candidate)) {
          return candidate;
        }
      }
      if (uri.host == 'u' && uri.pathSegments.isNotEmpty) {
        final candidate = uri.pathSegments.first.replaceAll('@', '').toLowerCase();
        if (RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(candidate)) {
          return candidate;
        }
      }
    }

    final handleMatch = RegExp(r'@?([a-zA-Z0-9_]{3,24})$').firstMatch(text);
    return handleMatch?.group(1)?.toLowerCase();
  }

  bool isConversationMuted(String convId) =>
      _mutedConversations.contains(convId);

  bool isContactSaved(String peerId) => _savedContactIds.contains(peerId);

  String? nicknameFor(String peerId) {
    final nick = _contactNicknames[peerId]?.trim();
    return (nick != null && nick.isNotEmpty) ? nick : null;
  }

  String displayNameFor(PeerUser peer) => nicknameFor(peer.id) ?? peer.displayName;

  ConversationPrefModel prefForConversation(String convId) =>
      _convPrefs[convId] ?? const ConversationPrefModel();

  bool isConversationHiddenInMainList(String convId) {
    final p = prefForConversation(convId);
    return p.isLocked || p.isRestricted;
  }

  bool matchesCustomList(String convId, String listName) =>
      prefForConversation(convId).chatLists.contains(listName);

  bool isBlocked(String userId) => _blockedUsers.any((u) => u.id == userId);

  Future<void> loadLocalPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final muted = prefs.getStringList(_kMutedConvsKey) ?? const [];
      _mutedConversations
        ..clear()
        ..addAll(muted);

      final saved = prefs.getStringList(_kSavedContactsKey) ?? const [];
      _savedContactIds
        ..clear()
        ..addAll(saved);

      final nickRaw = prefs.getString(_kContactNicknamesKey);
      if (nickRaw != null && nickRaw.isNotEmpty) {
        final decoded = Map<String, dynamic>.from(jsonDecode(nickRaw) as Map);
        _contactNicknames.clear();
        for (final entry in decoded.entries) {
          final v = entry.value?.toString().trim() ?? '';
          if (v.isNotEmpty) _contactNicknames[entry.key] = v;
        }
      }

      final extRaw = prefs.getString(_kExtSettingsKey);
      if (extRaw != null && extRaw.isNotEmpty) {
        _settings = AppSettingsModel.fromJson(
          Map<String, dynamic>.from(jsonDecode(extRaw) as Map),
        );
      }

      final convRaw = prefs.getString(_kConvPrefsKey);
      if (convRaw != null && convRaw.isNotEmpty) {
        final map = Map<String, dynamic>.from(jsonDecode(convRaw) as Map);
        _convPrefs.clear();
        for (final entry in map.entries) {
          if (entry.value is Map) {
            _convPrefs[entry.key] = ConversationPrefModel.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            );
          }
        }
      }

      final devRaw = prefs.getString(_kLinkedDevicesKey);
      if (devRaw != null && devRaw.isNotEmpty) {
        final list = jsonDecode(devRaw) as List;
        _linkedDevices = list
            .map(
              (e) => LinkedDeviceModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
      }

      final blockedRaw = prefs.getString(_kBlockedUsersKey);
      if (blockedRaw != null && blockedRaw.isNotEmpty) {
        final list = jsonDecode(blockedRaw) as List;
        _blockedUsers = list
            .map((e) => PeerUser.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persistConvPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        _convPrefs.map((k, v) => MapEntry(k, v.toJson())),
      );
      await prefs.setString(_kConvPrefsKey, encoded);
    } catch (_) {}
  }

  Future<void> updateConversationPref(
    String myUserId,
    String convId,
    ConversationPrefModel next,
  ) async {
    _convPrefs[convId] = next;
    notifyListeners();
    await _persistConvPrefs();
  }

  Future<void> toggleConversationMute(
    String convId, {
    String muteLabel = 'Always',
  }) async {
    if (_mutedConversations.contains(convId) && muteLabel == 'Off') {
      _mutedConversations.remove(convId);
    } else if (_mutedConversations.contains(convId) && muteLabel == 'Always') {
      _mutedConversations.remove(convId);
      muteLabel = 'Off';
    } else {
      _mutedConversations.add(convId);
    }
    _convPrefs[convId] = prefForConversation(convId).copyWith(muteLabel: muteLabel);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _kMutedConvsKey,
        _mutedConversations.toList(),
      );
      await _persistConvPrefs();
    } catch (_) {}
  }

  Future<void> toggleSavedContact(String myUserId, PeerUser peer) async {
    final wasSaved = _savedContactIds.contains(peer.id);
    if (wasSaved) {
      _savedContactIds.remove(peer.id);
    } else {
      _savedContactIds.add(peer.id);
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _kSavedContactsKey,
        _savedContactIds.toList(),
      );
    } catch (_) {}
  }

  Future<void> setContactNickname(
    String myUserId,
    PeerUser peer,
    String nickname,
  ) async {
    final clean = nickname.trim();
    if (clean.isEmpty) {
      _contactNicknames.remove(peer.id);
    } else {
      _contactNicknames[peer.id] = clean;
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kContactNicknamesKey, jsonEncode(_contactNicknames));
    } catch (_) {}
  }

  Future<void> linkDeviceFromCode(String myUserId, String rawCode) async {
    final clean = rawCode.trim();
    final label = clean.startsWith('HC_PAIR:')
        ? clean.substring('HC_PAIR:'.length).trim()
        : (clean.isEmpty ? 'HashChat Web Companion' : clean);
    final device = LinkedDeviceModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      deviceName: label.isEmpty ? 'Companion Device' : label,
      platform: clean.contains('Desktop') ? 'Desktop App' : 'Android / Web',
      lastActiveAt: DateTime.now(),
    );
    _linkedDevices = [device, ..._linkedDevices];
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kLinkedDevicesKey,
        jsonEncode(_linkedDevices.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
    if (_firebaseReady && myUserId.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(myUserId)
            .collection('linked_devices')
            .doc(device.id)
            .set(device.toJson());
      } catch (_) {}
    }
  }

  Future<void> unlinkDevice(String myUserId, String id) async {
    _linkedDevices = _linkedDevices.where((d) => d.id != id).toList();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kLinkedDevicesKey,
        jsonEncode(_linkedDevices.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
    if (_firebaseReady && myUserId.isNotEmpty && id.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(myUserId)
            .collection('linked_devices')
            .doc(id)
            .delete();
      } catch (_) {}
    }
  }

  Future<void> unlinkAllDevices(String myUserId) async {
    final prev = List<LinkedDeviceModel>.from(_linkedDevices);
    _linkedDevices = const [];
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLinkedDevicesKey, '[]');
    } catch (_) {}
    if (_firebaseReady && myUserId.isNotEmpty && prev.isNotEmpty) {
      try {
        final db = FirebaseFirestore.instance;
        final batch = db.batch();
        for (final d in prev) {
          if (d.id.isEmpty) continue;
          batch.delete(
            db.collection('users').doc(myUserId).collection('linked_devices').doc(d.id),
          );
        }
        await batch.commit();
      } catch (_) {}
    }
  }

  void seedInitial(AppSettingsModel initial) {
    _settings = initial;
    themeController.applyFromServer(
      initial.themeMode,
      fontSize: initial.fontSize,
    );
    notifyListeners();
  }

  Future<void> loadFromServer(String myUserId) async {
    await loadLocalPrefs();
    if (_firebaseReady && myUserId.isNotEmpty) {
      final db = FirebaseFirestore.instance;
      try {
        final results = await Future.wait([
          db.collection('users').doc(myUserId).collection('settings').doc('prefs').get(),
          db.collection('users').doc(myUserId).collection('blocked').get(),
          db.collection('users').doc(myUserId).collection('linked_devices').get(),
        ]);
        final prefsDoc = results[0] as DocumentSnapshot<Map<String, dynamic>>;
        if (prefsDoc.exists && prefsDoc.data() != null) {
          _settings = AppSettingsModel.fromJson(prefsDoc.data()!);
        }
        final blockedSnap = results[1] as QuerySnapshot<Map<String, dynamic>>;
        if (blockedSnap.docs.isNotEmpty) {
          _blockedUsers = blockedSnap.docs.map((d) {
            final m = Map<String, dynamic>.from(d.data());
            m['id'] = d.id;
            return PeerUser.fromJson(m);
          }).toList();
        }
        final devicesSnap = results[2] as QuerySnapshot<Map<String, dynamic>>;
        if (devicesSnap.docs.isNotEmpty) {
          _linkedDevices = devicesSnap.docs.map((d) {
            final m = Map<String, dynamic>.from(d.data());
            m['id'] = d.id;
            return LinkedDeviceModel.fromJson(m);
          }).toList();
        }
      } catch (_) {}
    }
    themeController.applyFromServer(
      _settings.themeMode,
      fontSize: _settings.fontSize,
    );
    notifyListeners();
  }

  Future<void> updateSettings(String myUserId, AppSettingsModel next) async {
    _settings = next;
    themeController.applyFromServer(next.themeMode, fontSize: next.fontSize);
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kExtSettingsKey, next.encodeLocalJson());
    } catch (_) {}

    if (_firebaseReady && myUserId.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(myUserId)
            .collection('settings')
            .doc('prefs')
            .set(
          {
            'theme_mode': next.themeMode,
            'font_size': next.fontSize,
            'last_seen_visibility': next.lastSeenVisibility,
            'about_visibility': next.aboutVisibility,
            'read_receipts': next.readReceipts,
            'notifications_enabled': next.notificationsEnabled,
            'extended_json': next.toExtendedJson(),
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          SetOptions(merge: true),
        );
      } catch (_) {}
    }
  }

  Future<void> toggleBlock(String myUserId, PeerUser peer, bool block) async {
    if (block) {
      if (!_blockedUsers.any((u) => u.id == peer.id)) {
        _blockedUsers = [..._blockedUsers, peer];
      }
    } else {
      _blockedUsers = _blockedUsers.where((u) => u.id != peer.id).toList();
    }
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kBlockedUsersKey,
        jsonEncode(_blockedUsers.map((u) => u.toJson()).toList()),
      );
    } catch (_) {}
    if (_firebaseReady && myUserId.isNotEmpty && peer.id.isNotEmpty) {
      try {
        final ref = FirebaseFirestore.instance
            .collection('users')
            .doc(myUserId)
            .collection('blocked')
            .doc(peer.id);
        if (block) {
          await ref.set({
            'id': peer.id,
            'peer_id': peer.id,
            'handle': peer.handle,
            'display_name': peer.displayName,
            'about': peer.about,
            'avatar_color': peer.avatarColor,
            'blocked_at': DateTime.now().toUtc().toIso8601String(),
          });
        } else {
          await ref.delete();
        }
      } catch (_) {}
    }
  }

  Future<void> reportUser(
    String myUserId,
    PeerUser peer, {
    required String reason,
    String details = '',
    bool alsoBlock = true,
  }) async {
    if (alsoBlock) {
      await toggleBlock(myUserId, peer, true);
    }
  }

  Future<void> applyRemoteAdminConfig(
    Map<String, dynamic> cfg, {
    void Function(String version, String notes, String url)? onNewUpdate,
  }) async {
    final nextPhoto = cfg['allowPhotoSharing'] is bool
        ? cfg['allowPhotoSharing'] as bool
        : _settings.allowPhotoSharing;
    final nextVideo = cfg['allowVideoSharing'] is bool
        ? cfg['allowVideoSharing'] as bool
        : _settings.allowVideoSharing;
    final nextDark = cfg['allowDarkMode'] is bool
        ? cfg['allowDarkMode'] as bool
        : _settings.allowDarkMode;
    final nextStatus = cfg['allowStatuses'] is bool
        ? cfg['allowStatuses'] as bool
        : _settings.allowStatuses;
    final nextCall = cfg['allowCalling'] is bool
        ? cfg['allowCalling'] as bool
        : _settings.allowCalling;
    final nextBanner =
        cfg['adminAnnouncement']?.toString() ?? _settings.adminAnnouncement;
    final nextVersion =
        cfg['version']?.toString() ?? _settings.latestAppVersion;
    final nextUrl = cfg['apk_url']?.toString() ?? _settings.latestApkUrl;
    final nextNotes = cfg['notes']?.toString() ?? _settings.latestUpdateNotes;

    final prevVersion = _settings.latestAppVersion;
    final changed = nextPhoto != _settings.allowPhotoSharing ||
        nextVideo != _settings.allowVideoSharing ||
        nextDark != _settings.allowDarkMode ||
        nextStatus != _settings.allowStatuses ||
        nextCall != _settings.allowCalling ||
        nextBanner != _settings.adminAnnouncement ||
        nextVersion != _settings.latestAppVersion ||
        nextUrl != _settings.latestApkUrl ||
        nextNotes != _settings.latestUpdateNotes;

    if (!changed) return;

    _settings = _settings.copyWith(
      allowPhotoSharing: nextPhoto,
      allowVideoSharing: nextVideo,
      allowDarkMode: nextDark,
      allowStatuses: nextStatus,
      allowCalling: nextCall,
      adminAnnouncement: nextBanner,
      latestAppVersion: nextVersion,
      latestApkUrl: nextUrl,
      latestUpdateNotes: nextNotes,
      themeMode: nextDark ? _settings.themeMode : 'light',
    );
    if (!nextDark) {
      themeController.applyFromServer('light', fontSize: _settings.fontSize);
    }
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kExtSettingsKey, _settings.encodeLocalJson());
    } catch (_) {}

    if (nextVersion != prevVersion && nextVersion != '1.0.0') {
      onNewUpdate?.call(nextVersion, nextNotes, nextUrl);
    }
  }

  void clearMemory() {
    _settings = const AppSettingsModel();
    _blockedUsers = const [];
    _mutedConversations.clear();
    _savedContactIds.clear();
    _contactNicknames.clear();
    _convPrefs.clear();
    _linkedDevices = const [];
    notifyListeners();
  }
}
