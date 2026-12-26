import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Handles built-in device notification sounds, banners, and incoming call alerts
/// across both foreground and background states without requiring external audio setup.
class NotificationService extends ChangeNotifier {
  static const String _kMessagesChannelId = 'hashchat_messages_v3';
  static const String _kCallsChannelId = 'hashchat_calls_v3';
  static const String _kUpdatesChannelId = 'hashchat_updates_v1';
  static const String _kSoundPrefKey = 'hc_notif_sound';
  static const String _kVibratePrefKey = 'hc_notif_vibrate';
  static const String _kCallRingPrefKey = 'hc_call_ring';
  static const String _kRingtoneNameKey = 'hc_ringtone_name';
  static const String _kBgSyncConfigKey = 'hc_bg_sync_config';
  static const MethodChannel _keepAliveChannel = MethodChannel(
    'com.hashchat.supabase/keep_alive',
  );

  static const List<String> ringtoneOptions = [
    'Default HashChat Pulse',
    'Classic Crystal Bell',
    'Deep Cyber Chime',
    'Minimal Beep',
  ];

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _soundEnabled = true;
  bool _vibrateEnabled = true;
  bool _callRingtoneEnabled = true;
  String _ringtoneName = 'Default HashChat Pulse';

  void Function(Map<String, dynamic> data)? onNotificationTap;
  VoidCallback? onNetworkRestored;

  bool get soundEnabled => _soundEnabled;
  bool get vibrateEnabled => _vibrateEnabled;
  bool get callRingtoneEnabled => _callRingtoneEnabled;
  String get ringtoneName => _ringtoneName;

  Future<void> initialize() async {
    await _loadPrefs();
    if (_initialized || kIsWeb) return;

    if (defaultTargetPlatform == TargetPlatform.android) {
      _keepAliveChannel.setMethodCallHandler((call) async {
        if (call.method == 'onNetworkRestored') {
          onNetworkRestored?.call();
        }
      });
    }

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (resp) {
          final payload = resp.payload;
          if (payload != null && payload.isNotEmpty) {
            try {
              final map = Map<String, dynamic>.from(jsonDecode(payload) as Map);
              onNotificationTap?.call(map);
            } catch (_) {}
          }
        },
      );

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _kMessagesChannelId,
            'HashChat Messages',
            description: 'Real-time message notifications with built-in alert sound',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _kCallsChannelId,
            'HashChat Calls',
            description: 'Incoming audio & video call ringtone notifications',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _kUpdatesChannelId,
            'HashChat App Updates',
            description: 'Official HashChat update & developer alerts',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
      }
      _initialized = true;
    } catch (_) {}
  }

  Future<void> requestPermission() async {
    try {
      await Permission.notification.request();
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    } catch (_) {}
  }

  Future<void> startNativeKeepAlive() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _keepAliveChannel.invokeMethod<void>('startService');
    } catch (_) {}
  }

  Future<void> stopNativeKeepAlive() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _keepAliveChannel.invokeMethod<void>('stopService');
    } catch (_) {}
  }

  Future<void> setAppForegroundState(bool isForeground) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _keepAliveChannel.invokeMethod<void>(
        'setForeground',
        {'isForeground': isForeground},
      );
    } catch (_) {}
  }

  Future<void> syncBackgroundConfig({
    required String url,
    required String anonKey,
    required String accessToken,
    required String refreshToken,
    required String userId,
    required bool notificationsEnabled,
    Map<String, String> peerNames = const {},
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kBgSyncConfigKey,
        jsonEncode({
          'url': url,
          'anonKey': anonKey,
          'accessToken': accessToken,
          'refreshToken': refreshToken,
          'userId': userId,
          'notificationsEnabled': notificationsEnabled,
          'peers': peerNames,
        }),
      );
    } catch (_) {}
  }

  Future<void> clearBackgroundConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kBgSyncConfigKey);
    } catch (_) {}
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundEnabled = prefs.getBool(_kSoundPrefKey) ?? true;
      _vibrateEnabled = prefs.getBool(_kVibratePrefKey) ?? true;
      _callRingtoneEnabled = prefs.getBool(_kCallRingPrefKey) ?? true;
      _ringtoneName =
          prefs.getString(_kRingtoneNameKey) ?? 'Default HashChat Pulse';
    } catch (_) {}
  }

  Future<void> setPreferences({
    bool? soundEnabled,
    bool? vibrateEnabled,
    bool? callRingtoneEnabled,
    String? ringtoneName,
  }) async {
    if (soundEnabled != null) _soundEnabled = soundEnabled;
    if (vibrateEnabled != null) _vibrateEnabled = vibrateEnabled;
    if (callRingtoneEnabled != null) {
      _callRingtoneEnabled = callRingtoneEnabled;
    }
    if (ringtoneName != null) _ringtoneName = ringtoneName;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSoundPrefKey, _soundEnabled);
      await prefs.setBool(_kVibratePrefKey, _vibrateEnabled);
      await prefs.setBool(_kCallRingPrefKey, _callRingtoneEnabled);
      await prefs.setString(_kRingtoneNameKey, _ringtoneName);
    } catch (_) {}
  }

  Future<void> playRingtonePreview() async {
    try {
      await SystemSound.play(SystemSoundType.alert);
      await HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  Future<bool> openExternalUrl(String url) async {
    final clean = url.trim();
    if (clean.isEmpty) return false;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final ok = await _keepAliveChannel.invokeMethod<bool>(
        'openUrl',
        {'url': clean},
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// Plays an instant built-in feedback cue for active-chat incoming messages.
  Future<void> playForegroundCue() async {
    if (_soundEnabled) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
    if (_vibrateEnabled) {
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
    }
  }

  Future<void> showMessageNotification({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String messageText,
    bool notificationsMasterEnabled = true,
  }) async {
    if (!notificationsMasterEnabled) return;
    if (!_initialized) await initialize();
    if (!_initialized) return;

    try {
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _kMessagesChannelId,
          'HashChat Messages',
          channelDescription:
              'Real-time message notifications with built-in alert sound',
          importance: Importance.max,
          priority: Priority.max,
          playSound: _soundEnabled,
          enableVibration: _vibrateEnabled,
          category: AndroidNotificationCategory.message,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: _soundEnabled,
          presentBadge: true,
        ),
      );

      await _plugin.show(
        id: conversationId.hashCode & 0x7FFFFFFF,
        title: senderName,
        body: messageText,
        notificationDetails: details,
        payload: jsonEncode({
          'type': 'message',
          'conversation_id': conversationId,
          'sender_id': senderId,
        }),
      );
    } catch (_) {}
  }

  Future<void> showIncomingCallNotification({
    required String callId,
    required String callerName,
    required bool isVideo,
  }) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;

    try {
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _kCallsChannelId,
          'HashChat Calls',
          channelDescription: 'Incoming audio & video calls',
          importance: Importance.max,
          priority: Priority.max,
          playSound: _callRingtoneEnabled,
          enableVibration: _vibrateEnabled,
          fullScreenIntent: true,
          ongoing: true,
          autoCancel: false,
          category: AndroidNotificationCategory.call,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: _callRingtoneEnabled,
        ),
      );

      await _plugin.show(
        id: callId.hashCode & 0x7FFFFFFF,
        title: isVideo ? 'Incoming Video Call' : 'Incoming Audio Call',
        body: callerName,
        notificationDetails: details,
        payload: jsonEncode({
          'type': 'call',
          'call_id': callId,
        }),
      );
    } catch (_) {}
  }

  Future<void> showAppUpdateNotification({
    required String version,
    required String notes,
    required String url,
  }) async {
    if (!_initialized) await initialize();
    if (!_initialized) return;

    try {
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _kUpdatesChannelId,
          'HashChat App Updates',
          channelDescription: 'Official HashChat update & developer alerts',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      );

      await _plugin.show(
        id: 880100,
        title: 'New HashChat Update (v$version)',
        body: notes.isEmpty
            ? 'A new version is ready on GitHub. Tap to update!'
            : notes,
        notificationDetails: details,
        payload: jsonEncode({
          'type': 'app_update',
          'version': version,
          'notes': notes,
          'apk_url': url,
        }),
      );
    } catch (_) {}
  }

  Future<void> cancelNotificationForCall(String callId) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: callId.hashCode & 0x7FFFFFFF);
    } catch (_) {}
  }

  /// Toggles native Android FLAG_SECURE screenshot/screen-recording protection.
  Future<void> setSecureScreen(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _keepAliveChannel.invokeMethod('setSecureScreen', {
        'enabled': enabled,
      });
    } catch (_) {}
  }
}
