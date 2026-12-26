import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/features/auth/services/auth_service.dart';

/// Cloud Firestore synced user profile controller.
class ProfileService extends ChangeNotifier {
  ProfileService({
    required this.authService,
    this.useFirebase = true,
  });

  final AuthService authService;
  final bool useFirebase;

  bool get _firebaseReady => useFirebase && Firebase.apps.isNotEmpty;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  Future<bool> updateProfile({
    required String displayName,
    required String about,
    required String avatarColor,
  }) async {
    final user = authService.currentUser;
    if (user == null) return false;
    _isSaving = true;
    notifyListeners();
    try {
      final cleanName =
          displayName.trim().isEmpty ? user.displayName : displayName.trim();
      final cleanAbout = about.trim();
      final mergedAvatarSpec = AppColors.composeAvatarSpec(
        hex: AppColors.extractHex(avatarColor),
        dpBase64: AppColors.extractBase64(avatarColor),
        statusesPayload: AppColors.extractStatusesPayload(avatarColor) ??
            AppColors.extractStatusesPayload(user.avatarColor),
        adminPayload: AppColors.extractAdminPayload(avatarColor) ??
            AppColors.extractAdminPayload(user.avatarColor),
      );

      final updatedUser = user.copyWith(
        displayName: cleanName,
        about: cleanAbout,
        avatarColor: mergedAvatarSpec,
      );

      if (_firebaseReady) {
        final db = FirebaseFirestore.instance;
        final nowIso = DateTime.now().toUtc().toIso8601String();
        final batch = db.batch();
        batch.set(
          db.collection('users').doc(user.id),
          {
            'id': user.id,
            'handle': user.handle,
            'display_name': cleanName,
            'about': cleanAbout,
            'avatar_color': mergedAvatarSpec,
            'updated_at': nowIso,
          },
          SetOptions(merge: true),
        );
        batch.set(
          db.collection('handles').doc(user.handle),
          {
            'uid': user.id,
            'handle': user.handle,
            'display_name': cleanName,
          },
          SetOptions(merge: true),
        );
        try {
          final myStatuses = await db
              .collection('statuses')
              .where('user_id', isEqualTo: user.id)
              .get();
          for (final doc in myStatuses.docs) {
            batch.update(doc.reference, {
              'owner_name': cleanName,
              'owner_color': mergedAvatarSpec,
              'updated_at': nowIso,
            });
          }
        } catch (_) {}
        await batch.commit();
      }

      authService.updateLocalUser(updatedUser);
      return true;
    } catch (_) {
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
