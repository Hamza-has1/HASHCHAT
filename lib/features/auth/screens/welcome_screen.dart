import 'package:flutter/material.dart';
import 'package:hashchat_supabase/core/app_scope.dart';
import 'package:hashchat_supabase/core/theme/app_colors.dart';
import 'package:hashchat_supabase/core/theme/app_theme.dart';
import 'package:hashchat_supabase/core/widgets/futuristic_widgets.dart';
import 'package:hashchat_supabase/features/auth/screens/login_screen.dart';
import 'package:hashchat_supabase/features/auth/screens/signup_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final deps = AppScope.of(context);

    return Scaffold(
      body: FuturisticAmbientBackground(
        intensity: 1.15,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const LuxuryGoldBadge(
                          label: 'ATELIER EDITION',
                          icon: Icons.auto_awesome_rounded,
                        ),
                        Material(
                          color: isDark ? AppColors.darkCard : AppColors.white,
                          shape: const CircleBorder(),
                          elevation: 4,
                          shadowColor: AppColors.black.withValues(alpha: 0.16),
                          clipBehavior: Clip.antiAlias,
                          child: IconButton(
                            tooltip: isDark ? 'Day Mode' : 'Night Mode',
                            onPressed: () => deps.themeController
                                .toggleDayNight(Theme.of(context).brightness),
                            icon: Icon(
                              isDark
                                  ? Icons.light_mode_rounded
                                  : Icons.dark_mode_rounded,
                              size: 19,
                              color: isDark
                                  ? AppColors.white
                                  : AppColors.purplePrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 620),
                      curve: Curves.easeOutBack,
                      tween: Tween(begin: 0.84, end: 1.0),
                      builder: (_, scale, child) => Transform.scale(
                        scale: scale,
                        child: Opacity(
                          opacity: scale.clamp(0.0, 1.0),
                          child: child,
                        ),
                      ),
                      child: Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          gradient: AppColors.heroGradient,
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.purpleBright
                                  .withValues(alpha: 0.40),
                              blurRadius: 34,
                              spreadRadius: 2,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.tag_rounded,
                          size: 54,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    LuxuryEntrance(
                      delayMs: 80,
                      child: Text(
                        'Welcome to HashChat',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.7,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LuxuryEntrance(
                      delayMs: 140,
                      child: Text(
                        'Bespoke, private messaging powered by unique @handles.\nCrafted for effortless international connection.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                              height: 1.55,
                            ),
                      ),
                    ),
                    const Spacer(),
                    LuxuryEntrance(
                      delayMs: 180,
                      child: LuxuryButton(
                        label: 'Create New Handle (Sign Up)',
                        icon: Icons.person_add_alt_1_rounded,
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SignUpScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    LuxuryEntrance(
                      delayMs: 220,
                      child: LuxuryButton(
                        label: 'I Already Have an Account (Log In)',
                        outlined: true,
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'HASHCHAT ATELIER',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.8,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
