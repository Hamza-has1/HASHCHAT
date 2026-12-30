import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/features/auth/widgets/handle_input_field.dart';
import 'package:hashchat_supabase/features/auth/widgets/password_input_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _handleCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _handleCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final deps = AppScope.of(context);
    final ok = await deps.authService.login(
      handle: _handleCtrl.text,
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      final uid = deps.authService.currentUser!.id;
      deps.settingsService.seedInitial(deps.authService.initialSettings);
      await deps.settingsService.loadFromServer(uid);
      unawaited(
        deps.notificationService.setSecureScreen(
          deps.settingsService.settings.securityNotifications,
        ),
      );
      unawaited(deps.fcmService.initializeForUser(uid));
      await deps.chatService.startSession();
      await deps.statusService.initialize();
      await deps.roomService.initialize();
      await deps.callService.initialize();
      await deps.notificationService.requestPermission();
      unawaited(deps.notificationService.startNativeKeepAlive());
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } else {
      final err = deps.authService.errorMessage ?? 'Login failed';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authService;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Log In'),
      ),
      body: FuturisticAmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: LuxuryEntrance(
                  child: LuxuryCard(
                    gilded: true,
                    padding: const EdgeInsets.all(22),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const LuxuryIconBadge(
                                icon: Icons.key_rounded,
                                gold: true,
                                size: 46,
                                iconSize: 22,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Welcome Back',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Enter your registered @handle and password.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: isDark
                                                ? AppColors.darkTextSecondary
                                                : AppColors.lightTextSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          HandleInputField(controller: _handleCtrl),
                          const SizedBox(height: 16),
                          PasswordInputField(
                            controller: _passwordCtrl,
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 26),
                          AnimatedBuilder(
                            animation: auth,
                            builder: (_, _) => LuxuryButton(
                              label: 'Log In',
                              icon: Icons.arrow_forward_rounded,
                              loading: auth.isLoading,
                              onPressed: auth.isLoading ? null : _submit,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
