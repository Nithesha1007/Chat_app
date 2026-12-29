import 'dart:io';

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

/// Shows who reacted to a message, grouped by All + per emoji,
/// with tap-to-remove on the user's own reaction.
Future<void> showReactionDetailsSheet(
  BuildContext context,
  MessageEntity message, {
  required VoidCallback onRemoveMine,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => _ReactionDetailsBody(
      message: message,
      onRemoveMine: () {
        Navigator.pop(ctx);
        onRemoveMine();
      },
    ),
  );
}

class _ReactionDetailsBody extends StatefulWidget {
  const _ReactionDetailsBody({
    required this.message,
    required this.onRemoveMine,
  });

  final MessageEntity message;
  final VoidCallback onRemoveMine;

  @override
  State<_ReactionDetailsBody> createState() => _ReactionDetailsBodyState();
}

class _ReactionDetailsBodyState extends State<_ReactionDetailsBody> {
  String _filter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final logByUser = {for (final r in widget.message.reactionLog) r.user: r};
    final rows = [
      for (final e in widget.message.reactions.entries)
        (
          user: e.key,
          emoji: e.value,
          time: logByUser[e.key]?.time ?? widget.message.time,
        ),
    ];
    final emojis = rows.map((r) => r.emoji).toSet().toList();
    final filtered = _filter == 'ALL'
        ? rows
        : rows.where((r) => r.emoji == _filter).toList();

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Reactions',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('All ${rows.length}'),
                    selected: _filter == 'ALL',
                    onSelected: (_) => setState(() => _filter = 'ALL'),
                  ),
                ),
                for (final e in emojis)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ReactionGlyph(glyph: e, size: 18),
                          const SizedBox(width: 4),
                          Text('${rows.where((r) => r.emoji == e).length}'),
                        ],
                      ),
                      selected: _filter == e,
                      onSelected: (_) => setState(() => _filter = e),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final r = filtered[i];
                final isMe = r.user == 'me';
                final displayName = isMe ? 'You' : r.user;
                return ListTile(
                  leading: AppAvatar(name: displayName, size: 38),
                  title: Text(
                    displayName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    isMe
                        ? 'Tap to remove • ${DateFormatter.clock(r.time)}'
                        : DateFormatter.clock(r.time),
                    style: TextStyle(color: p.textSecondary, fontSize: 12),
                  ),
                  trailing: _ReactionGlyph(glyph: r.emoji, size: 24),
                  onTap: isMe ? widget.onRemoveMine : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReactionGlyph extends StatelessWidget {
  const _ReactionGlyph({required this.glyph, required this.size});
  final String glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (glyph.startsWith('sticker:')) {
      final path = glyph.substring('sticker:'.length);
      if (File(path).existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.file(
            File(path),
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      }
      return Icon(Icons.broken_image_outlined,
          size: size, color: AppColors.inkSoft);
    }
    return Text(glyph, style: TextStyle(fontSize: size));
  }
}
