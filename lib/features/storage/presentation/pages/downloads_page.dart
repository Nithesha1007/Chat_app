import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/format.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/domain/entities/media_item.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:namma_chat/features/storage/presentation/bloc/storage_bloc.dart';
import 'package:open_filex/open_filex.dart';

class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});

  String _ruleLabel(String value) => switch (value) {
        'never' => 'Never',
        'always' => 'Wi-Fi and mobile data',
        _ => 'Wi-Fi only',
      };

  Future<void> _pickRule(
    BuildContext context, {
    required String title,
    required String current,
    required ValueChanged<String> onSelected,
  }) async {
    const options = [
      ('never', 'Never'),
      ('wifi', 'Wi-Fi only'),
      ('always', 'Wi-Fi and mobile data'),
    ];
    final picked = await showModalBottomSheet<String>(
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
                title,
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            for (final o in options)
              ListTile(
                leading: Icon(
                  current == o.$1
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
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final settingsCubit = context.read<SettingsCubit>();

    return DarkHeaderScaffold(
      title: 'Downloads',
      showBack: true,
      body: BlocListener<StorageBloc, StorageState>(
        listenWhen: (p, c) =>
            c.errorMessage != null && p.errorMessage != c.errorMessage,
        listener: (context, s) =>
            AppSnackBar.show(context, s.errorMessage!, isError: true),
        child: ResponsiveCenter(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Auto-download',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              BlocBuilder<SettingsCubit, SettingsEntity>(
                builder: (context, s) => Container(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: palette.border.withValues(alpha: 0.45)),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.photo_outlined,
                            color: AppColors.lavenderDark),
                        title: const Text('Photos'),
                        subtitle: Text(_ruleLabel(s.autoDownloadPhotos)),
                        onTap: () => _pickRule(
                          context,
                          title: 'Auto-download photos',
                          current: s.autoDownloadPhotos,
                          onSelected: (v) => settingsCubit
                              .update(s.copyWith(autoDownloadPhotos: v)),
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.videocam_outlined,
                            color: AppColors.lavenderDark),
                        title: const Text('Videos'),
                        subtitle: Text(_ruleLabel(s.autoDownloadVideos)),
                        onTap: () => _pickRule(
                          context,
                          title: 'Auto-download videos',
                          current: s.autoDownloadVideos,
                          onSelected: (v) => settingsCubit
                              .update(s.copyWith(autoDownloadVideos: v)),
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.insert_drive_file_outlined,
                            color: AppColors.lavenderDark),
                        title: const Text('Documents'),
                        subtitle: Text(_ruleLabel(s.autoDownloadDocuments)),
                        onTap: () => _pickRule(
                          context,
                          title: 'Auto-download documents',
                          current: s.autoDownloadDocuments,
                          onSelected: (v) => settingsCubit
                              .update(s.copyWith(autoDownloadDocuments: v)),
                        ),
                      ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.mic_none_rounded,
                            color: AppColors.lavenderDark),
                        title: const Text('Voice messages'),
                        subtitle: Text(_ruleLabel(s.autoDownloadVoice)),
                        onTap: () => _pickRule(
                          context,
                          title: 'Auto-download voice messages',
                          current: s.autoDownloadVoice,
                          onSelected: (v) => settingsCubit
                              .update(s.copyWith(autoDownloadVoice: v)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'These rules start working when messages come from the cloud.',
                style: text.bodySmall?.copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: 24),
              Text('Files',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              BlocBuilder<StorageBloc, StorageState>(
                builder: (context, state) {
                  if (state.loading) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator.adaptive()),
                    );
                  }
                  if (state.items.isEmpty) {
                    return const EmptyState(
                      icon: Icons.download_done_rounded,
                      title: 'No downloaded files',
                      message: 'Files saved from chats will show up here.',
                    );
                  }

                  final groups = <(String, List<MediaItem>)>[
                    (
                      'Photos',
                      state.items
                          .where((e) => e.type == MessageType.image)
                          .toList()
                    ),
                    (
                      'Videos',
                      state.items
                          .where((e) => e.type == MessageType.video)
                          .toList()
                    ),
                    (
                      'Documents',
                      state.items
                          .where((e) => e.type == MessageType.document)
                          .toList()
                    ),
                    (
                      'Voice messages',
                      state.items
                          .where((e) => e.type == MessageType.voice)
                          .toList()
                    ),
                  ];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final g in groups)
                        if (g.$2.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 8, bottom: 6),
                            child: Text(
                              g.$1,
                              style: text.labelLarge?.copyWith(
                                color: AppColors.lavenderDark,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          for (final item in g.$2)
                            Dismissible(
                              key: ValueKey('dl_${item.path}'),
                              direction: DismissDirection.endToStart,
                              onDismissed: (_) => context
                                  .read<StorageBloc>()
                                  .add(StorageFileDeleted(item.path)),
                              background: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: palette.danger.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: Icon(Icons.delete_outline_rounded,
                                    color: palette.danger),
                              ),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: palette.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: palette.border.withValues(alpha: 0.4)),
                                ),
                                child: ListTile(
                                  leading: Icon(_iconFor(item.type),
                                      color: AppColors.lavenderDark),
                                  title: Text(item.fileName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  subtitle: Text(
                                      '${item.conversationName} · ${formatFileSize(item.sizeBytes)}'),
                                  trailing: IconButton(
                                    tooltip: 'Delete file',
                                    icon: Icon(Icons.delete_outline_rounded,
                                        color: palette.danger),
                                    onPressed: () => context
                                        .read<StorageBloc>()
                                        .add(StorageFileDeleted(item.path)),
                                  ),
                                  onTap: () => OpenFilex.open(item.path),
                                ),
                              ),
                            ),
                        ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(MessageType type) => switch (type) {
        MessageType.image => Icons.photo_outlined,
        MessageType.video => Icons.videocam_outlined,
        MessageType.document => Icons.insert_drive_file_outlined,
        MessageType.voice => Icons.mic_none_rounded,
        MessageType.canvas => Icons.draw_outlined,
        MessageType.poll => Icons.poll_outlined,
        MessageType.challenge => Icons.bolt_rounded,
        MessageType.puzzle => Icons.extension_outlined,
        MessageType.text || MessageType.system => Icons.insert_drive_file_outlined,
      };
}
