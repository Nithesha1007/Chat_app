import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/app_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/widgets/app_logo.dart';
import 'package:namma_chat/core/widgets/soft_blobs.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:namma_chat/features/splash/presentation/cubit/splash_cubit.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return BlocListener<SplashCubit, SplashState>(
      listener: (context, state) {
        switch (state.destination) {
          case SplashDestination.onboarding:
            context.go(AppRoutes.onboarding);
          case SplashDestination.login:
            context.go(AppRoutes.login);
          case SplashDestination.home:
            context.read<AuthBloc>().add(const AuthCheckRequested());
            context.go(AppRoutes.home);
          case null:
            break;
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.ink,
          body: Stack(
            children: [
              // Faint concentric rings
              Center(
                child: Container(
                  width: 340,
                  height: 340,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.cream.withValues(alpha: 0.05),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      width: 230,
                      height: 230,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.cream.withValues(alpha: 0.07),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(
                top: 24,
                left: 0,
                right: 0,
                child: Opacity(
                  opacity: 0.85,
                  child: SoftBlobs(variant: SoftBlobVariant.welcome, height: 220),
                ),
              ),
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1200),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) => Opacity(
                    opacity: value.clamp(0.0, 1.0),
                    child: Transform.scale(scale: 0.8 + 0.2 * value, child: child),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppLogo(size: 84),
                      const SizedBox(height: 24),
                      Text(
                        'Namma Chat',
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.cream,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Chat smarter, together',
                        style: text.bodyLarge?.copyWith(
                          color: AppColors.cream.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
