import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/settings_tiles.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return DarkHeaderScaffold(
      title: 'Notifications',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 560,
        child: BlocBuilder<SettingsCubit, SettingsEntity>(
          builder: (context, s) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SwitchTile(
                title: 'Notification sound',
                subtitle: 'Play a sound for new messages.',
                value: s.notificationSound,
                onChanged: (v) => cubit.update(s.copyWith(notificationSound: v)),
              ),
              SettingsTile(
                icon: Icons.music_note_outlined,
                label: 'Notification tone',
                subtitle: s.notificationSoundPath == null ? 'Default' : 'Custom audio',
                onTap: () => context.push('/notification-sound'),
              ),
              SwitchTile(
                title: 'Message preview',
                subtitle: 'Show message text inside the notification.',
                value: s.messagePreview,
                onChanged: (v) => cubit.update(s.copyWith(messagePreview: v)),
              ),
              const SizedBox(height: 8),
              Text(
                'Your choices are saved. Real push notifications (FCM) are added in Phase 3.',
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
