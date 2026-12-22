import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/format.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/storage/presentation/bloc/storage_bloc.dart';

class StoragePage extends StatelessWidget {
  const StoragePage({super.key});

  Future<bool> _confirm(BuildContext context, String title, String message) async {
    final ok = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: context.palette.danger)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;

    return DarkHeaderScaffold(
      title: 'Storage',
      showBack: true,
      body: BlocListener<StorageBloc, StorageState>(
        listenWhen: (p, c) =>
            c.errorMessage != null && p.errorMessage != c.errorMessage,
        listener: (context, s) =>
            AppSnackBar.show(context, s.errorMessage!, isError: true),
        child: ResponsiveCenter(
          maxWidth: 720,
          child: BlocBuilder<StorageBloc, StorageState>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator.adaptive());
              }
              if (state.items.isEmpty) {
                return RefreshIndicator.adaptive(
                  onRefresh: () async =>
                      context.read<StorageBloc>().add(const StorageRefreshed()),
                  child: ListView(
                    children: const [
                      SizedBox(height: 80),
                      EmptyState(
                        icon: Icons.storage_rounded,
                        title: 'No media stored',
                        message: 'Photos, videos, documents and voice notes will appear here.',
                      ),
                    ],
                  ),
                );
              }

              final total = state.totalBytes;
              final photos = state.bytesFor(MessageType.image);
              final videos = state.bytesFor(MessageType.video);
              final docs = state.bytesFor(MessageType.document);
              final voice = state.bytesFor(MessageType.voice);
              final chats = state.byChat;

              return RefreshIndicator.adaptive(
                onRefresh: () async =>
                    context.read<StorageBloc>().add(const StorageRefreshed()),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: palette.border.withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total used',
                              style: text.labelMedium
                                  ?.copyWith(color: palette.textSecondary)),
                          const SizedBox(height: 4),
                          Text(
                            formatFileSize(total),
                            style: text.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 14),
                          _BreakdownBar(
                            total: total,
                            photos: photos,
                            videos: videos,
                            docs: docs,
                            voice: voice,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 14,
                            runSpacing: 8,
                            children: [
                              _LegendDot(
                                  color: AppColors.lavenderDark,
                                  label: 'Photos (${formatFileSize(photos)})'),
                              _LegendDot(
                                  color: AppColors.lavender,
                                  label: 'Videos (${formatFileSize(videos)})'),
                              _LegendDot(
                                  color: AppColors.tanDark,
                                  label: 'Documents (${formatFileSize(docs)})'),
                              _LegendDot(
                                  color: AppColors.online,
                                  label: 'Voice (${formatFileSize(voice)})'),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text('By chat',
                        style: text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    for (final c in chats)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: palette.border.withValues(alpha: 0.4)),
                        ),
                        child: ListTile(
                          leading: AppAvatar(name: c.conversationName, size: 42),
                          title: Text(c.conversationName,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          trailing: Text(
                            formatFileSize(c.totalBytes),
                            style: text.labelLarge?.copyWith(
                              color: AppColors.lavenderDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onTap: () async {
                            final ok = await _confirm(
                              context,
                              'Delete media of this chat?',
                              'Media files in ${c.conversationName} will be deleted. Messages stay.',
                            );
                            if (ok && context.mounted) {
                              context
                                  .read<StorageBloc>()
                                  .add(StorageChatCleared(c.conversationId));
                            }
                          },
                        ),
                      ),
                    const SizedBox(height: 18),
                    AppButton(
                      label: 'Clear all media',
                      icon: Icons.delete_sweep_outlined,
                      isOutlined: true,
                      onPressed: () async {
                        final ok = await _confirm(
                          context,
                          'Clear all media?',
                          'All downloaded media files will be removed from this device. Messages stay.',
                        );
                        if (ok && context.mounted) {
                          context
                              .read<StorageBloc>()
                              .add(const StorageAllCleared());
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BreakdownBar extends StatelessWidget {
  const _BreakdownBar({
    required this.total,
    required this.photos,
    required this.videos,
    required this.docs,
    required this.voice,
  });

  final int total;
  final int photos;
  final int videos;
  final int docs;
  final int voice;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 12,
        child: Row(
          children: [
            if (photos > 0)
              Expanded(
                flex: photos,
                child: const ColoredBox(color: AppColors.lavenderDark),
              ),
            if (videos > 0)
              Expanded(
                flex: videos,
                child: const ColoredBox(color: AppColors.lavender),
              ),
            if (docs > 0)
              Expanded(
                flex: docs,
                child: const ColoredBox(color: AppColors.tanDark),
              ),
            if (voice > 0)
              Expanded(
                flex: voice,
                child: const ColoredBox(color: AppColors.online),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
