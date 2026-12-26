import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/services/fcm_service.dart';
import 'package:hashchat_supabase/core/services/notification_service.dart';
import 'package:hashchat_supabase/core/theme/theme_controller.dart';
import 'package:hashchat_supabase/features/auth/services/auth_service.dart';
import 'package:hashchat_supabase/features/calls/services/call_service.dart';
import 'package:hashchat_supabase/features/chat/services/chat_service.dart';
import 'package:hashchat_supabase/features/chat/services/media_service.dart';
import 'package:hashchat_supabase/features/profile/services/profile_service.dart';
import 'package:hashchat_supabase/features/rooms/services/room_service.dart';
import 'package:hashchat_supabase/features/settings/services/settings_service.dart';
import 'package:hashchat_supabase/features/status/services/status_service.dart';

class HashChatSupabaseDependencies {
  HashChatSupabaseDependencies({
    this.usePersistentAuth = true,
  }) {
    final useFirebase = usePersistentAuth;
    themeController = ThemeController();
    notificationService = NotificationService();
    fcmService = FcmService(notificationService: notificationService);
    mediaService = MediaService(useFirebase: useFirebase);
    authService = AuthService(
      themeController: themeController,
      usePersistentStorage: usePersistentAuth,
      useFirebase: useFirebase,
    );
    settingsService = SettingsService(
      themeController: themeController,
      useFirebase: useFirebase,
    );
    profileService = ProfileService(
      authService: authService,
      useFirebase: useFirebase,
    );
    chatService = ChatService(
      authService: authService,
      notificationService: notificationService,
      settingsService: settingsService,
      mediaService: mediaService,
      usePersistentStorage: usePersistentAuth,
      useFirebase: useFirebase,
    );
    callService = CallService(
      authService: authService,
      chatService: chatService,
      notificationService: notificationService,
    );
    statusService = StatusService(
      authService: authService,
      mediaService: mediaService,
      usePersistentStorage: usePersistentAuth,
      useFirebase: useFirebase,
    );
    roomService = RoomService(
      authService: authService,
      usePersistentStorage: usePersistentAuth,
      useFirebase: useFirebase,
    );
  }

  final bool usePersistentAuth;
  late final ThemeController themeController;
  late final NotificationService notificationService;
  late final FcmService fcmService;
  late final MediaService mediaService;
  late final AuthService authService;
  late final SettingsService settingsService;
  late final ProfileService profileService;
  late final ChatService chatService;
  late final CallService callService;
  late final StatusService statusService;
  late final RoomService roomService;

  void dispose() {
    fcmService.dispose();
    authService.dispose();
    chatService.dispose();
    callService.dispose();
    statusService.dispose();
    roomService.dispose();
  }
}

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.deps,
    required super.child,
  });

  final HashChatSupabaseDependencies deps;

  static HashChatSupabaseDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.deps;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => deps != oldWidget.deps;
}
