import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/services/notification_sound_service.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:namma_chat/injection_container.dart';

class NotificationSoundPage extends StatelessWidget {
  const NotificationSoundPage({super.key});

  Future<void> _pickSound(BuildContext context, SettingsEntity s) async {
    if (kIsWeb) {
      AppSnackBar.show(context, 'Custom audio works on mobile/desktop');
      return;
    }
    try {
      sl<AppLockCubit>().ignoreNextResume();
      final file = await FilePicker.pickFile(type: FileType.audio);
      if (file == null || file.path == null || !context.mounted) return;
      final saved = await MediaStorage.saveCopy(file.path!);
      if (!context.mounted) return;
      context.read<SettingsCubit>().update(s.copyWith(notificationSoundPath: saved));
      AppSnackBar.show(context, 'Notification sound updated');
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.show(context, 'Could not pick audio file', isError: true);
      }
    }
  }

  String _fileName(String path) {
    final parts = path.split(RegExp(r'[/\\]'));
    return parts.isEmpty ? path : parts.last;
  }

  @override
  Widget build(BuildContext context) {
    final soundService = sl<NotificationSoundService>();
    final palette = context.palette;

    return DarkHeaderScaffold(
      title: 'Notification sound',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 560,
        child: BlocBuilder<SettingsCubit, SettingsEntity>(
          builder: (context, s) {
            final isDefault = s.notificationSoundPath == null;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDefault
                          ? AppColors.lavenderDark
                          : palette.border.withValues(alpha: 0.5),
                      width: isDefault ? 1.6 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: Icon(
                      isDefault
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: AppColors.lavenderDark,
                    ),
                    title: const Text('Default',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('System alert tone'),
                    trailing: IconButton(
                      tooltip: 'Preview',
                      icon: const Icon(Icons.play_arrow_rounded),
                      onPressed: () => soundService.playPreview(),
                    ),
                    onTap: () => context
                        .read<SettingsCubit>()
                        .update(s.copyWith(clearNotificationSoundPath: true)),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: !isDefault
                          ? AppColors.lavenderDark
                          : palette.border.withValues(alpha: 0.5),
                      width: !isDefault ? 1.6 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: Icon(
                      !isDefault
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: AppColors.lavenderDark,
                    ),
                    title: const Text('Choose from device',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      isDefault
                          ? 'Pick an audio file from storage'
                          : _fileName(s.notificationSoundPath!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: !isDefault
                        ? IconButton(
                            tooltip: 'Preview',
                            icon: const Icon(Icons.play_arrow_rounded),
                            onPressed: () =>
                                soundService.playPreview(path: s.notificationSoundPath),
                          )
                        : const Icon(Icons.audio_file_outlined),
                    onTap: () => _pickSound(context, s),
                  ),
                ),
                if (!isDefault)
                  AppButton(
                    label: 'Reset to default',
                    isOutlined: true,
                    onPressed: () => context
                        .read<SettingsCubit>()
                        .update(s.copyWith(clearNotificationSoundPath: true)),
                  ),
                const SizedBox(height: 16),
                Text(
                  'Real push notifications will use this sound when Firebase is connected.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: palette.textSecondary),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
