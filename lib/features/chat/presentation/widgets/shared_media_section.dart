import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/format.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_info_bloc.dart';
import 'package:namma_chat/features/chat/presentation/pages/image_viewer_page.dart';
import 'package:open_filex/open_filex.dart';

/// Media / Docs / Links of a chat. Needs a ChatInfoBloc above it.
class SharedMediaSection extends StatefulWidget {
  const SharedMediaSection({super.key});

  @override
  State<SharedMediaSection> createState() => _SharedMediaSectionState();
}

class _SharedMediaSectionState extends State<SharedMediaSection> {
  int _tab = 0; // 0 media, 1 docs, 2 links

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatInfoBloc, ChatInfoState>(
      builder: (context, info) => Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text('Media ${info.media.length}')),
                ButtonSegment(value: 1, label: Text('Docs ${info.docs.length}')),
                ButtonSegment(value: 2, label: Text('Links ${info.links.length}')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          const SizedBox(height: 12),
          if (info.loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator.adaptive(),
            )
          else
            SharedContentView(tab: _tab, info: info),
        ],
      ),
    );
  }
}

class SharedContentView extends StatelessWidget {
  const SharedContentView({super.key, required this.tab, required this.info});
  final int tab;
  final ChatInfoState info;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget empty(String label) => Padding(
          padding: const EdgeInsets.all(24),
          child: Text(label, style: text.bodyMedium?.copyWith(color: context.palette.textSecondary)),
        );

    if (tab == 0) {
      if (info.media.isEmpty) return empty('No photos or videos yet');
      return GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final m in info.media)
            GestureDetector(
              onTap: () async {
                if (m.type == MessageType.image) {
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) =>
                        ImageViewerPage(path: m.mediaPath!, title: m.fileName ?? 'Photo'),
                  ));
                } else {
                  await OpenFilex.open(m.mediaPath!);
                }
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: m.type == MessageType.image
                    ? Image.file(File(m.mediaPath!), fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: context.palette.surfaceAlt))
                    : Container(
                        color: AppColors.ink,
                        child: const Icon(Icons.play_circle_fill_rounded,
                            color: Colors.white70, size: 36),
                      ),
              ),
            ),
        ],
      );
    }

    if (tab == 1) {
      if (info.docs.isEmpty) return empty('No documents yet');
      return Column(
        children: [
          for (final m in info.docs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.insert_drive_file_rounded,
                  color: AppColors.lavenderDark),
              title: Text(m.fileName ?? 'Document', maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${formatFileSize(m.fileSize)}  ${DateFormatter.dayLabel(m.time)}'),
              onTap: () => OpenFilex.open(m.mediaPath!),
            ),
        ],
      );
    }

    if (info.links.isEmpty) return empty('No links yet');
    return Column(
      children: [
        for (final l in info.links)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link_rounded, color: AppColors.lavenderDark),
            title: Text(l.url, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(DateFormatter.dayLabel(l.time)),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: l.url));
              if (context.mounted) AppSnackBar.show(context, 'Link copied');
            },
          ),
      ],
    );
  }
}
