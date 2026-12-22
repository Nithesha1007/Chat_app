import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_logo.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';

class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lockCubit = context.read<AppLockCubit>();
    final settings = context.read<SettingsCubit>().state;
    if (state == AppLifecycleState.paused) {
      lockCubit.onPaused();
    } else if (state == AppLifecycleState.resumed) {
      lockCubit.onResumed(settings);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppLockCubit, bool>(
      builder: (context, locked) {
        if (!locked) return widget.child;
        return Stack(
          children: [
            widget.child,
            const Positioned.fill(child: _LockPage()),
          ],
        );
      },
    );
  }
}

class _LockPage extends StatefulWidget {
  const _LockPage();

  @override
  State<_LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<_LockPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AppLockCubit>().authenticate();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(size: 84),
                  const SizedBox(height: 24),
                  Text(
                    'Namma Chat is locked',
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Verify your identity to continue',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: palette.textSecondary),
                  ),
                  const SizedBox(height: 28),
                  AppButton(
                    label: 'Unlock',
                    icon: Icons.lock_open_rounded,
                    onPressed: () => context.read<AppLockCubit>().authenticate(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
