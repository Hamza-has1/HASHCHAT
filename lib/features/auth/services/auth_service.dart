import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hashchat_supabase/core/theme/theme_controller.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/settings/models/app_settings_model.dart';

/// Real worldwide Firebase Auth + Cloud Firestore `@handle` authentication
/// controller with clean in-memory fallback for offline unit tests.
class AuthService extends ChangeNotifier {
  AuthService({
    required this.themeController,
    this.usePersistentStorage = true,
    this.useFirebase = true,
  });

  static const String _kCachedUserKey = 'hc_cached_auth_user_v2';
  static const String _kLocalAccountsKey = 'hc_local_accounts_v2';
  static const String _kSyntheticDomain = 'hashchat.app';

  final ThemeController themeController;
  final bool usePersistentStorage;
  final bool useFirebase;

  AuthUser? _currentUser;
  final AppSettingsModel _initialSettings = const AppSettingsModel();
  final Map<String, Map<String, dynamic>> _memoryAccounts = {};
  bool _isLoading = false;
  bool _isRestoring = false;
  bool _isAppInForeground = true;
  String? _errorMessage;
  void Function(Map<String, dynamic> payload)? onPresenceBroadcast;
  VoidCallback? onSessionRefreshed;

  bool get _firebaseReady => useFirebase && Firebase.apps.isNotEmpty;
  fb_auth.FirebaseAuth get _auth => fb_auth.FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  AuthUser? get currentUser => _currentUser;
  AppSettingsModel get initialSettings => _initialSettings;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  bool get isRestoring => _isRestoring;
  bool get isAppInForeground => _isAppInForeground;
  String? get errorMessage => _errorMessage;

  static String normalizeHandle(String raw) =>
      raw.trim().toLowerCase().replaceFirst(RegExp(r'^@+'), '');

  static String _handleToEmail(String cleanHandle) =>
      '$cleanHandle@$_kSyntheticDomain';

  void setAppForeground(bool isForeground) {
    _isAppInForeground = isForeground;
    unawaited(pushPresenceNow(force: true));
  }

  Future<void> pushPresenceNow({bool force = false}) async {
    final uid = _currentUser?.id;
    if (uid == null) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    onPresenceBroadcast?.call({
      'id': uid,
      'is_online': _isAppInForeground,
      'last_seen_at': nowIso,
    });
    if (_firebaseReady && _auth.currentUser != null) {
      try {
        await _db.collection('users').doc(uid).set(
          {
            'is_online': _isAppInForeground,
            'last_seen_at': nowIso,
            'updated_at': nowIso,
          },
          SetOptions(merge: true),
        );
      } catch (_) {}
    }
  }

  Future<bool> preloadCachedUser() async {
    if (_currentUser != null) return true;
    if (!usePersistentStorage) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kCachedUserKey);
      if (raw == null || raw.isEmpty) return false;
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final cached = AuthUser.fromJson(map);
      if (cached.id.isEmpty) return false;
      if (_firebaseReady && _auth.currentUser == null) {
        return false;
      }
      _currentUser = cached.copyWith(isOnline: true);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveCachedUser(AuthUser user) async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kCachedUserKey, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<void> _clearCachedUser() async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kCachedUserKey);
    } catch (_) {}
  }

  Future<Map<String, Map<String, dynamic>>> _loadAccounts() async {
    if (!usePersistentStorage) return _memoryAccounts;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kLocalAccountsKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      return decoded.map(
        (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveAccounts(Map<String, Map<String, dynamic>> accounts) async {
    if (!usePersistentStorage) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLocalAccountsKey, jsonEncode(accounts));
    } catch (_) {}
  }

  Future<bool> restoreSession() async {
    if (_isRestoring) return isAuthenticated;
    _isRestoring = true;
    try {
      if (_firebaseReady) {
        final fbUser = _auth.currentUser;
        if (fbUser == null) {
          _currentUser = null;
          await _clearCachedUser();
          notifyListeners();
          return false;
        }
        final snap = await _db.collection('users').doc(fbUser.uid).get();
        if (snap.exists && snap.data() != null) {
          final data = Map<String, dynamic>.from(snap.data()!);
          data['id'] = fbUser.uid;
          _currentUser = AuthUser.fromJson(data).copyWith(isOnline: true);
          await _saveCachedUser(_currentUser!);
          unawaited(pushPresenceNow(force: true));
          onSessionRefreshed?.call();
          notifyListeners();
          return true;
        }
        final fallbackHandle =
            (fbUser.email ?? '').split('@').first.toLowerCase();
        if (fallbackHandle.isNotEmpty) {
          final user = AuthUser(
            id: fbUser.uid,
            handle: fallbackHandle,
            displayName: fbUser.displayName?.trim().isNotEmpty == true
                ? fbUser.displayName!.trim()
                : fallbackHandle,
            about: 'Hey there! I am using HashChat.',
            avatarColor: '#4E1380',
            isOnline: true,
            lastSeenAt: DateTime.now(),
          );
          _currentUser = user;
          await _saveCachedUser(user);
          onSessionRefreshed?.call();
          notifyListeners();
          return true;
        }
        return false;
      }

      final hadCached = await preloadCachedUser();
      if (hadCached) {
        onSessionRefreshed?.call();
      }
      return hadCached;
    } catch (_) {
      return isAuthenticated;
    } finally {
      _isRestoring = false;
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<({bool valid, bool available, String? reason})> checkHandle(
    String rawHandle,
  ) async {
    final clean = normalizeHandle(rawHandle);
    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(clean)) {
      return (
        valid: false,
        available: false,
        reason: 'Use 3-24 characters (a-z, 0-9, _)',
      );
    }

    if (_firebaseReady) {
      try {
        final doc = await _db.collection('handles').doc(clean).get();
        final taken = doc.exists;
        return (
          valid: true,
          available: !taken,
          reason: taken ? '@$clean is already taken' : null,
        );
      } catch (e) {
        return (
          valid: true,
          available: true,
          reason: null,
        );
      }
    }

    final accounts = await _loadAccounts();
    final taken = accounts.containsKey(clean);
    return (
      valid: true,
      available: !taken,
      reason: taken ? '@$clean is already taken' : null,
    );
  }

  Future<bool> signUp({
    required String handle,
    required String displayName,
    required String password,
    required String avatarColor,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanHandle = normalizeHandle(handle);
      final avail = await checkHandle(cleanHandle);
      if (!avail.valid || !avail.available) {
        _errorMessage = avail.reason ?? 'Handle is not available';
        return false;
      }

      final cleanDisplayName =
          displayName.trim().isEmpty ? cleanHandle : displayName.trim();
      final nowIso = DateTime.now().toUtc().toIso8601String();

      if (_firebaseReady) {
        final cred = await _auth.createUserWithEmailAndPassword(
          email: _handleToEmail(cleanHandle),
          password: password,
        );
        final fbUser = cred.user;
        if (fbUser == null) {
          _errorMessage = 'Could not create Firebase account';
          return false;
        }
        await fbUser.updateDisplayName(cleanDisplayName);

        final user = AuthUser(
          id: fbUser.uid,
          handle: cleanHandle,
          displayName: cleanDisplayName,
          about: 'Hey there! I am using HashChat.',
          avatarColor: avatarColor,
          isOnline: true,
          lastSeenAt: DateTime.tryParse(nowIso),
        );

        final batch = _db.batch();
        batch.set(_db.collection('handles').doc(cleanHandle), {
          'uid': fbUser.uid,
          'handle': cleanHandle,
          'display_name': cleanDisplayName,
          'created_at': nowIso,
        });
        batch.set(_db.collection('users').doc(fbUser.uid), {
          'id': fbUser.uid,
          'handle': cleanHandle,
          'display_name': cleanDisplayName,
          'about': user.about,
          'avatar_color': avatarColor,
          'is_online': true,
          'last_seen_at': nowIso,
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        await batch.commit();

        _currentUser = user;
        await _saveCachedUser(user);
        themeController.applyFromServer(
          _initialSettings.themeMode,
          fontSize: _initialSettings.fontSize,
        );
        return true;
      }

      final user = AuthUser(
        id: 'user_${cleanHandle}_${DateTime.now().millisecondsSinceEpoch}',
        handle: cleanHandle,
        displayName: cleanDisplayName,
        about: 'Hey there! I am using HashChat.',
        avatarColor: avatarColor,
        isOnline: true,
        lastSeenAt: DateTime.tryParse(nowIso),
      );

      final accounts = await _loadAccounts();
      accounts[cleanHandle] = {
        'password': password,
        'user': user.toJson(),
      };
      await _saveAccounts(accounts);

      _currentUser = user;
      await _saveCachedUser(user);
      themeController.applyFromServer(
        _initialSettings.themeMode,
        fontSize: _initialSettings.fontSize,
      );
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      _errorMessage = switch (e.code) {
        'email-already-in-use' => '@${normalizeHandle(handle)} is already registered',
        'weak-password' => 'Password must be at least 6 characters',
        'network-request-failed' => 'Network error. Check your internet connection.',
        _ => e.message ?? 'Sign up failed (${e.code})',
      };
      return false;
    } catch (e) {
      _errorMessage = 'Sign up failed: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String handle,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cleanHandle = normalizeHandle(handle);
      if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(cleanHandle)) {
        _errorMessage = 'Invalid @handle format';
        return false;
      }

      if (_firebaseReady) {
        final cred = await _auth.signInWithEmailAndPassword(
          email: _handleToEmail(cleanHandle),
          password: password,
        );
        final fbUser = cred.user;
        if (fbUser == null) {
          _errorMessage = 'Login failed';
          return false;
        }
        final nowIso = DateTime.now().toUtc().toIso8601String();
        final snap = await _db.collection('users').doc(fbUser.uid).get();
        AuthUser user;
        if (snap.exists && snap.data() != null) {
          final data = Map<String, dynamic>.from(snap.data()!);
          data['id'] = fbUser.uid;
          user = AuthUser.fromJson(data).copyWith(isOnline: true);
        } else {
          user = AuthUser(
            id: fbUser.uid,
            handle: cleanHandle,
            displayName: fbUser.displayName?.trim().isNotEmpty == true
                ? fbUser.displayName!.trim()
                : cleanHandle,
            about: 'Hey there! I am using HashChat.',
            avatarColor: '#4E1380',
            isOnline: true,
            lastSeenAt: DateTime.now(),
          );
          await _db.collection('users').doc(fbUser.uid).set({
            'id': fbUser.uid,
            'handle': cleanHandle,
            'display_name': user.displayName,
            'about': user.about,
            'avatar_color': user.avatarColor,
            'is_online': true,
            'last_seen_at': nowIso,
            'created_at': nowIso,
            'updated_at': nowIso,
          }, SetOptions(merge: true));
        }

        await _db.collection('users').doc(fbUser.uid).set(
          {'is_online': true, 'last_seen_at': nowIso, 'updated_at': nowIso},
          SetOptions(merge: true),
        );

        _currentUser = user;
        await _saveCachedUser(user);
        return true;
      }

      final accounts = await _loadAccounts();
      final record = accounts[cleanHandle];
      if (record == null || record['password']?.toString() != password) {
        _errorMessage = 'Incorrect @handle or password';
        return false;
      }

      final user = AuthUser.fromJson(
        Map<String, dynamic>.from(record['user'] as Map),
      ).copyWith(isOnline: true);
      _currentUser = user;
      await _saveCachedUser(user);
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      _errorMessage = switch (e.code) {
        'user-not-found' || 'wrong-password' || 'invalid-credential' =>
          'Incorrect @handle or password',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'network-request-failed' => 'Network error. Check your internet connection.',
        _ => e.message ?? 'Login failed (${e.code})',
      };
      return false;
    } catch (e) {
      _errorMessage = 'Login failed: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateLocalUser(AuthUser next) {
    _currentUser = next;
    unawaited(_saveCachedUser(next));
    if (!_firebaseReady) {
      unawaited(_syncAccountRecord(next));
    }
    notifyListeners();
  }

  Future<void> _syncAccountRecord(AuthUser next) async {
    final accounts = await _loadAccounts();
    final existing = accounts[next.handle];
    if (existing != null) {
      existing['user'] = next.toJson();
      await _saveAccounts(accounts);
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _currentUser;
    if (user == null) return false;

    if (_firebaseReady && _auth.currentUser != null) {
      try {
        final fbUser = _auth.currentUser!;
        final cred = fb_auth.EmailAuthProvider.credential(
          email: fbUser.email ?? _handleToEmail(user.handle),
          password: currentPassword,
        );
        await fbUser.reauthenticateWithCredential(cred);
        await fbUser.updatePassword(newPassword);
        return true;
      } on fb_auth.FirebaseAuthException catch (e) {
        _errorMessage = e.message ?? 'Could not update password';
        notifyListeners();
        return false;
      }
    }

    final accounts = await _loadAccounts();
    final record = accounts[user.handle];
    if (record == null || record['password']?.toString() != currentPassword) {
      _errorMessage = 'Current password does not match';
      notifyListeners();
      return false;
    }
    record['password'] = newPassword;
    await _saveAccounts(accounts);
    return true;
  }

  Future<bool> deleteAccount({required String currentPassword}) async {
    final user = _currentUser;
    if (user == null) return false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      if (_firebaseReady && _auth.currentUser != null) {
        final fbUser = _auth.currentUser!;
        final cred = fb_auth.EmailAuthProvider.credential(
          email: fbUser.email ?? _handleToEmail(user.handle),
          password: currentPassword,
        );
        await fbUser.reauthenticateWithCredential(cred);
        final batch = _db.batch();
        batch.delete(_db.collection('handles').doc(user.handle));
        batch.delete(_db.collection('users').doc(user.id));
        await batch.commit();
        await fbUser.delete();
      } else {
        final accounts = await _loadAccounts();
        final record = accounts[user.handle];
        if (record == null || record['password']?.toString() != currentPassword) {
          _errorMessage = 'Current password does not match';
          return false;
        }
        accounts.remove(user.handle);
        await _saveAccounts(accounts);
      }
      _currentUser = null;
      await _clearCachedUser();
      return true;
    } on fb_auth.FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Could not delete account';
      return false;
    } catch (e) {
      _errorMessage = 'Could not delete account: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final uid = _currentUser?.id;
    if (_firebaseReady && uid != null && _auth.currentUser != null) {
      try {
        final nowIso = DateTime.now().toUtc().toIso8601String();
        await _db.collection('users').doc(uid).set(
          {'is_online': false, 'last_seen_at': nowIso, 'updated_at': nowIso},
          SetOptions(merge: true),
        );
      } catch (_) {}
      try {
        await _auth.signOut();
      } catch (_) {}
    }
    _currentUser = null;
    _errorMessage = null;
    await _clearCachedUser();
    notifyListeners();
  }
}
