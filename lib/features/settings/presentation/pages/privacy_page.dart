import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/settings_tiles.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  String _timeoutLabel(int seconds) => switch (seconds) {
        60 => '1 minute',
        300 => '5 minutes',
        _ => 'Immediately',
      };

  Future<void> _toggleAppLock(
    BuildContext context,
    SettingsCubit cubit,
    SettingsEntity s,
    bool enable,
  ) async {
    final lockCubit = context.read<AppLockCubit>();
    if (!enable) {
      await cubit.update(s.copyWith(appLockEnabled: false));
      lockCubit.unlock();
      return;
    }
    final supported = await lockCubit.isDeviceSupported();
    if (!supported) {
      if (context.mounted) {
        AppSnackBar.show(
          context,
          'No device lock screen or biometrics available',
          isError: true,
        );
      }
      return;
    }
    final ok = await lockCubit.authenticate(
      reason: 'Confirm your identity to enable App lock',
    );
    if (ok) {
      await cubit.update(s.copyWith(appLockEnabled: true));
    }
  }

  Future<void> _pickTimeout(
    BuildContext context,
    SettingsCubit cubit,
    SettingsEntity s,
  ) async {
    const options = [
      (0, 'Immediately'),
      (60, '1 minute'),
      (300, '5 minutes'),
    ];
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Lock after',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            for (final o in options)
              ListTile(
                leading: Icon(
                  s.appLockTimeoutSeconds == o.$1
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: AppColors.lavenderDark,
                ),
                title: Text(o.$2),
                onTap: () => Navigator.pop(ctx, o.$1),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) {
      await cubit.update(s.copyWith(appLockTimeoutSeconds: picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return DarkHeaderScaffold(
      title: 'Privacy',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 560,
        child: BlocBuilder<SettingsCubit, SettingsEntity>(
          builder: (context, s) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SwitchTile(
                title: 'Hide last seen',
                subtitle: 'Others will not see when you were last online.',
                value: s.hideLastSeen,
                onChanged: (v) => cubit.update(s.copyWith(hideLastSeen: v)),
              ),
              SwitchTile(
                title: 'Profile visible to everyone',
                subtitle: 'Turn off to show your profile only to your contacts.',
                value: s.profileVisible,
                onChanged: (v) => cubit.update(s.copyWith(profileVisible: v)),
              ),
              SwitchTile(
                title: 'Read receipts',
                subtitle: 'Let others know when you have seen their message.',
                value: s.readReceipts,
                onChanged: (v) => cubit.update(s.copyWith(readReceipts: v)),
              ),
              SwitchTile(
                title: 'App lock',
                subtitle: 'Require fingerprint, face or PIN to open Namma Chat.',
                value: s.appLockEnabled,
                onChanged: (v) => _toggleAppLock(context, cubit, s, v),
              ),
              if (s.appLockEnabled)
                SettingsTile(
                  icon: Icons.timer_outlined,
                  label: 'Lock after',
                  subtitle: _timeoutLabel(s.appLockTimeoutSeconds),
                  onTap: () => _pickTimeout(context, cubit, s),
                ),
              BlocBuilder<ChatListBloc, ChatListState>(
                builder: (context, chatState) {
                  final blockedCount = chatState.conversations
                      .where((c) => c.isBlocked && !c.isGroup)
                      .length;
                  return SettingsTile(
                    icon: Icons.block_rounded,
                    label: 'Blocked contacts',
                    subtitle: blockedCount == 0
                        ? 'None'
                        : '$blockedCount blocked',
                    onTap: () => context.push('/blocked'),
                  );
                },
              ),
              SettingsTile(
                icon: Icons.password_rounded,
                label: 'Change password',
                onTap: () => context.push('/change-password'),
              ),
              SettingsTile(
                icon: Icons.enhanced_encryption_outlined,
                label: 'Secret space',
                subtitle: 'Hidden encrypted chats with a code word',
                onTap: () => context.push('/secret-space'),
              ),
              const SizedBox(height: 8),
              Text(
                'App lock and end-to-end encryption come in Phase 5.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.palette.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
