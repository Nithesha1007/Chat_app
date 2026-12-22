import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/services/invite_service.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/settings_tiles.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Log out?'),
        content: const Text('You can log back in anytime.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  Future<void> _deleteAccountFlow(BuildContext context) async {
    final palette = context.palette;
    final proceed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Delete account?'),
        content: const Text(
          'This removes your account, chats, media files, contacts, notifications and settings from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Continue', style: TextStyle(color: palette.danger)),
          ),
        ],
      ),
    );
    if (proceed != true || !context.mounted) return;

    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm your password'),
        content: TextField(
          controller: controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Password',
            prefixIcon: Icon(Icons.lock_outline_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Next'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (password == null || password.isEmpty || !context.mounted) return;

    final finalConfirm = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Delete permanently?'),
        content: const Text('Your account cannot be recovered once deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete account', style: TextStyle(color: palette.danger)),
          ),
        ],
      ),
    );
    if (finalConfirm == true && context.mounted) {
      context.read<AuthBloc>().add(AuthDeleteRequested(password));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) => c is AuthError,
      listener: (context, state) {
        if (state is AuthError) {
          AppSnackBar.show(context, state.message, isError: true);
        }
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        buildWhen: (p, c) => c is AuthAuthenticated,
        builder: (context, state) {
          final user = state is AuthAuthenticated ? state.user : null;
          final name = user?.name ?? 'Namma User';

          return DarkHeaderScaffold(
            title: 'Profile',
            bottomHeader: Row(
              children: [
                AppAvatar(name: name, size: 68, imagePath: user?.photoPath),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleLarge?.copyWith(
                          color: AppColors.cream,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (user != null) ...[
                        if (user.username != null && user.username!.isNotEmpty)
                          Text(
                            '@${user.username}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.lavender,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: AppColors.cream.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            body: ResponsiveCenter(
              maxWidth: 560,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  context.isCompact ? 96 : 24,
                ),
                children: [
                  if (user != null &&
                      (user.bio.isNotEmpty || user.phone.isNotEmpty)) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.palette.surfaceAlt.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (user.bio.isNotEmpty)
                            Text(user.bio, style: text.bodyMedium),
                          if (user.bio.isNotEmpty && user.phone.isNotEmpty)
                            const SizedBox(height: 4),
                          if (user.phone.isNotEmpty)
                            Text(
                              user.phone,
                              style: text.bodySmall?.copyWith(
                                  color: context.palette.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ],
                SettingsTile(
                  icon: Icons.edit_outlined,
                  label: 'Edit profile',
                  onTap: () => context.push('/edit-profile'),
                ),
                SettingsTile(
                  icon: Icons.star_outline_rounded,
                  label: 'Starred messages',
                  subtitle: 'Messages you saved',
                  onTap: () => context.push('/starred'),
                ),
                SettingsTile(
                  icon: Icons.palette_outlined,
                  label: 'Appearance',
                  subtitle: 'Font size and chat wallpaper',
                  onTap: () => context.push('/appearance'),
                ),
                SettingsTile(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  onTap: () => context.push('/notifications'),
                ),
                SettingsTile(
                  icon: Icons.lock_outline_rounded,
                  label: 'Privacy',
                  onTap: () => context.push('/privacy'),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8, left: 4),
                  child: Text(
                    'Storage and data',
                    style: text.labelLarge?.copyWith(
                      color: AppColors.lavenderDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                SettingsTile(
                  icon: Icons.storage_rounded,
                  label: 'Storage',
                  onTap: () => context.push('/storage'),
                ),
                SettingsTile(
                  icon: Icons.download_outlined,
                  label: 'Downloads',
                  onTap: () => context.push('/downloads'),
                ),
                SettingsTile(
                  icon: Icons.share_outlined,
                  label: 'Invite friends',
                  onTap: () => InviteService.shareInvite(context),
                ),
                SettingsTile(
                  icon: Icons.help_outline_rounded,
                  label: 'Help & support',
                  onTap: () => context.push('/help'),
                ),
                const SizedBox(height: 22),
                AppButton(
                  label: 'Log out',
                  icon: Icons.logout_rounded,
                  isOutlined: true,
                  onPressed: () => _confirmLogout(context),
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: context.palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: context.palette.danger.withValues(alpha: 0.4),
                    ),
                  ),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    leading: Icon(Icons.delete_forever_outlined,
                        color: context.palette.danger),
                    title: Text(
                      'Delete account',
                      style: TextStyle(
                        color: context.palette.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () => _deleteAccountFlow(context),
                  ),
                ),
              ],
            ),
          ),
          );
        },
      ),
    );
  }
}
