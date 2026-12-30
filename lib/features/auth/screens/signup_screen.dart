import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/widgets/avatar_color_selector.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/features/auth/widgets/handle_input_field.dart';
import 'package:hashchat_supabase/features/auth/widgets/password_input_field.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _handleCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String _selectedColor = AppColors.avatarPaletteHex.first;
  Timer? _debounce;
  bool? _handleAvailable;
  bool _checkingHandle = false;
  String? _handleHelper;

  @override
  void dispose() {
    _debounce?.cancel();
    _handleCtrl.dispose();
    _nameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _onHandleChanged(String val) {
    _debounce?.cancel();
    final cleaned = val.trim().toLowerCase().replaceFirst(RegExp(r'^@+'), '');
    if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(cleaned)) {
      setState(() {
        _handleAvailable = null;
        _handleHelper = null;
        _checkingHandle = false;
      });
      return;
    }

    final deps = AppScope.of(context);

    setState(() => _checkingHandle = true);
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final res = await deps.authService.checkHandle(cleaned);
        if (!mounted) return;
        setState(() {
          _checkingHandle = false;
          _handleAvailable = res.valid && res.available;
          _handleHelper = res.valid
              ? (res.available
                  ? '@$cleaned is available!'
                  : (res.reason ?? 'Already taken'))
              : res.reason;
        });
      } catch (_) {
        if (mounted) setState(() => _checkingHandle = false);
      }
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final deps = AppScope.of(context);
    final ok = await deps.authService.signUp(
      handle: _handleCtrl.text,
      displayName: _nameCtrl.text,
      password: _passwordCtrl.text,
      avatarColor: _selectedColor,
    );
    if (!mounted) return;
    if (ok) {
      final uid = deps.authService.currentUser!.id;
      deps.settingsService.seedInitial(deps.authService.initialSettings);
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
      final err = deps.authService.errorMessage ?? 'Sign up failed';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).authService;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Create Handle'),
      ),
      body: FuturisticAmbientBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                child: LuxuryEntrance(
                  child: LuxuryCard(
                    gilded: true,
                    padding: const EdgeInsets.all(18),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const LuxuryIconBadge(
                                icon: Icons.alternate_email_rounded,
                                gold: true,
                                size: 42,
                                iconSize: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Reserve Your Identity',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      'Choose a unique @handle so anyone can message you.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AvatarColorSelector(
                            selectedHex: _selectedColor,
                            onSelected: (hex) =>
                                setState(() => _selectedColor = hex),
                          ),
                          const SizedBox(height: 12),
                          HandleInputField(
                            controller: _handleCtrl,
                            onChanged: _onHandleChanged,
                            isAvailable: _handleAvailable,
                            isChecking: _checkingHandle,
                            helperText: _handleHelper,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _nameCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Display Name',
                              hintText: 'Ali Khan',
                              prefixIcon: Icon(Icons.person_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 12),
                          PasswordInputField(
                            controller: _passwordCtrl,
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 12),
                          PasswordInputField(
                            controller: _confirmCtrl,
                            label: 'Confirm Password',
                            validator: (val) {
                              if (val != _passwordCtrl.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: 16),
                          AnimatedBuilder(
                            animation: auth,
                            builder: (_, _) => LuxuryButton(
                              label: 'Create Account',
                              icon: Icons.auto_awesome_rounded,
                              height: 50,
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
