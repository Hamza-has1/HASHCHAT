import 'dart:async';
import 'dart:ui';
import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/theme/app_theme.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/features/auth/screens/welcome_screen.dart';
import 'package:hashchat_supabase/features/calls/screens/incoming_call_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/chat_detail_screen.dart';
import 'package:hashchat_supabase/features/chat/screens/contact_info_screen.dart';
import 'package:hashchat_supabase/features/home/screens/home_shell_screen.dart';
import 'package:hashchat_supabase/features/settings/services/settings_service.dart';
import 'package:hashchat_supabase/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) => true;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {}
  runApp(const HashChatSupabaseApp());
}

class HashChatSupabaseApp extends StatefulWidget {
  const HashChatSupabaseApp({
    super.key,
    this.deps,
    this.autoBootstrap = true,
  });

  final HashChatSupabaseDependencies? deps;
  final bool autoBootstrap;

  @override
  State<HashChatSupabaseApp> createState() => _HashChatSupabaseAppState();
}

class _HashChatSupabaseAppState extends State<HashChatSupabaseApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;
  late final HashChatSupabaseDependencies _deps;
  late final bool _ownsDeps;
  bool _bootstrapping = false;
  String? _activeIncomingCallId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsDeps = widget.deps == null;
    _deps = widget.deps ?? HashChatSupabaseDependencies();

    _deps.callService.onIncomingCallUi = (caller, isVideo, callId) {
      if (_activeIncomingCallId == callId) return;
      final nav = _navigatorKey.currentState;
      if (nav == null) return;
      _activeIncomingCallId = callId;
      nav
          .push(
            MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => IncomingCallScreen(
                caller: caller,
                isVideo: isVideo,
              ),
            ),
          )
          .whenComplete(() {
            if (_activeIncomingCallId == callId) {
              _activeIncomingCallId = null;
            }
          });
    };

    _deps.notificationService.onNotificationTap = (data) {
      if (data['type'] == 'message') {
        final convId = data['conversation_id']?.toString() ?? '';
        final peer = _deps.chatService.peerForConversation(convId);
        if (convId.isNotEmpty && peer != null) {
          _navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => ChatDetailScreen(
                conversationId: convId,
                initialPeer: peer,
              ),
            ),
          );
        }
      }
    };

    _deps.authService.onSessionRefreshed = () {
      unawaited(_deps.chatService.onSessionRefreshed());
      unawaited(_deps.statusService.reconnectRealtime());
      unawaited(_deps.roomService.reconnectRealtime());
    };

    _deps.notificationService.onNetworkRestored = () {
      unawaited(_deps.chatService.onNetworkRestored());
      unawaited(_deps.statusService.reconnectRealtime(force: true));
      unawaited(_deps.roomService.reconnectRealtime(force: true));
    };

    if (widget.autoBootstrap) {
      _bootstrapping = true;
      unawaited(_bootstrap());
    }
  }

  Future<void> _bootstrap() async {
    try {
      await Future.wait([
        _deps.themeController.loadLocal(),
        _deps.settingsService.loadLocalPrefs(),
        _deps.authService.preloadCachedUser(),
        _deps.chatService.preloadLocalCaches(),
      ]);
      if (mounted) {
        setState(() => _bootstrapping = false);
      }

      unawaited(_deps.notificationService.initialize());
      unawaited(_deps.callService.initialize());
      _listenDeepLinks();

      final restored = await _deps.authService.restoreSession();
      if (restored && _deps.authService.currentUser != null) {
        final uid = _deps.authService.currentUser!.id;
        _deps.settingsService.seedInitial(_deps.authService.initialSettings);
        await _deps.settingsService.loadFromServer(uid);
        unawaited(
          _deps.notificationService.setSecureScreen(
            _deps.settingsService.settings.securityNotifications,
          ),
        );
        unawaited(_deps.fcmService.initializeForUser(uid));
        unawaited(_deps.chatService.startSession());
        unawaited(_deps.statusService.initialize());
        unawaited(_deps.roomService.initialize());
        unawaited(_deps.notificationService.requestPermission());
        unawaited(_deps.notificationService.startNativeKeepAlive());
      }
    } catch (_) {
      if (mounted) {
        setState(() => _bootstrapping = false);
      }
    }
  }

  void _listenDeepLinks() {
    try {
      _linkSub?.cancel();
      _linkSub = _appLinks.uriLinkStream.listen(_handleIncomingUri);
    } catch (_) {}
  }

  Future<void> _handleIncomingUri(Uri uri) async {
    final handle = SettingsService.parseHandleFromInput(uri.toString());
    if (handle == null || !_deps.authService.isAuthenticated) return;
    try {
      final results = await _deps.chatService.searchUsers(handle);
      final peer = results.where((u) => u.handle.toLowerCase() == handle).isNotEmpty
          ? results.firstWhere((u) => u.handle.toLowerCase() == handle)
          : (results.isNotEmpty ? results.first : null);
      if (peer == null) return;
      final conv = await _deps.chatService.startDirectChat(peer);
      _navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => ContactInfoScreen(peer: peer, conversationId: conv.id),
        ),
      );
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isFg = state == AppLifecycleState.resumed;
    _deps.authService.setAppForeground(isFg);
    _deps.chatService.isAppInForeground = isFg;
    unawaited(_deps.notificationService.setAppForegroundState(isFg));

    if (isFg) {
      unawaited(_deps.chatService.syncOnResume());
      unawaited(_deps.statusService.reconnectRealtime());
      unawaited(_deps.roomService.reconnectRealtime());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _deps.chatService.markAppBackgrounded();
    }
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsDeps) {
      _deps.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      deps: _deps,
      child: AnimatedBuilder(
        animation: Listenable.merge([_deps.themeController, _deps.authService]),
        builder: (context, _) {
          final isDarkMode =
              _deps.themeController.themeMode == ThemeMode.dark;
          return MaterialApp(
            navigatorKey: _navigatorKey,
            title: 'HashChat',
            debugShowCheckedModeBanner: false,
            themeMode: _deps.themeController.themeMode,
            themeAnimationDuration: const Duration(milliseconds: 260),
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            home: _bootstrapping
                ? Scaffold(
                    body: FuturisticAmbientBackground(
                      baseColor: isDarkMode
                          ? AppColors.darkBackground
                          : AppColors.purpleDeep,
                      intensity: 1.4,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                gradient: AppColors.heroGradient,
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.purpleBright
                                        .withValues(alpha: 0.42),
                                    blurRadius: 32,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.tag_rounded,
                                size: 48,
                                color: AppColors.white,
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'HashChat',
                              style: TextStyle(
                                fontFamily: AppTheme.displayFont,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: AppColors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'ATELIER EDITION',
                              style: TextStyle(
                                fontFamily: AppTheme.displayFont,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.6,
                                color: AppColors.white.withValues(alpha: 0.72),
                              ),
                            ),
                            const SizedBox(height: 22),
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : (_deps.authService.isAuthenticated
                    ? const HomeShellScreen()
                    : const WelcomeScreen()),
          );
        },
      ),
    );
  }
}
