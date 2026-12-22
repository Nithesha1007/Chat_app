import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/theme/bubble_colors.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';

/// Tick icon state. Kept here so the widget has no feature dependency.
enum BubbleTicks { sent, delivered, seen }

/// Used by the chat room, the AI assistant and the appearance preview.
/// Only text / time / isMe are required - the rest is for the chat room.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.text,
    required this.time,
    required this.isMe,
    this.ticks,
    this.replyAuthor,
    this.replyText,
    this.isEdited = false,
    this.isForwarded = false,
    this.isDeleted = false,
    this.reactions = const [],
    this.attachment,
    this.isStarred = false,
    this.highlight = '',
    this.isCurrentMatch = false,
    this.senderName,
    this.mentions = false,
    this.onLongPress,
    this.myBubbleColor,
    this.showMeta = true,
  });

  final String text;
  final DateTime time;
  final bool isMe;
  final BubbleTicks? ticks; // only for my messages
  final String? replyAuthor;
  final String? replyText; // not null = this message is a reply
  final bool isEdited;
  final bool isForwarded;
  final bool isDeleted;
  final List<String> reactions; // emojis
  final Widget? attachment; // photo / video / document / voice view
  final bool isStarred;
  final String highlight; // in-chat search text
  final bool isCurrentMatch;
  final String? senderName; // group chats: who wrote it
  final bool mentions; // colour @name words
  final VoidCallback? onLongPress;
  final Color? myBubbleColor;
  final bool showMeta;

  @override
  Widget build(BuildContext context) {
    final maxWidth = math.min(MediaQuery.sizeOf(context).width * 0.75, 520.0);
    final theme = Theme.of(context).textTheme;
    final palette = context.palette;
    final brightness = Theme.of(context).brightness;
    final bubbleIdx = context.select<SettingsCubit, int>(
      (c) => c.state.bubbleColorIndex,
    );
    final meColor = myBubbleColor ?? BubbleColors.colorAt(bubbleIdx, brightness);
    final muted = palette.textSecondary;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onLongPress: onLongPress,
              child: Container(
                margin: EdgeInsets.only(
                  top: 3,
                  bottom: reactions.isEmpty && !showMeta ? 3 : 2,
                ),
                padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
                decoration: BoxDecoration(
                  color: isMe ? meColor : palette.surfaceAlt,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(22),
                    topRight: const Radius.circular(22),
                    bottomLeft: Radius.circular(isMe ? 22 : 6),
                    bottomRight: Radius.circular(isMe ? 6 : 22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (senderName != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          senderName!,
                          style: theme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _senderColor(senderName!),
                          ),
                        ),
                      ),
                    if (isForwarded && !isDeleted)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shortcut_rounded, size: 14, color: muted),
                            const SizedBox(width: 4),
                            Text('Forwarded',
                                style: theme.labelSmall?.copyWith(
                                    color: muted, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      ),
                    if (replyText != null && !isDeleted)
                      _ReplyPreview(author: replyAuthor ?? '', text: replyText!),
                    if (isDeleted)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.block_rounded, size: 16, color: muted),
                          const SizedBox(width: 6),
                          Text('This message was deleted',
                              style: theme.bodyMedium?.copyWith(
                                  color: muted, fontStyle: FontStyle.italic)),
                        ],
                      )
                    else ...[
                      if (attachment != null) attachment!,
                      if (text.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: attachment != null ? 6 : 0),
                          child: Text.rich(
                            TextSpan(
                              children: _spans(
                                text,
                                highlight,
                                isCurrentMatch,
                                theme.bodyLarge?.copyWith(height: 1.3),
                                mentions: mentions,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            if (reactions.isNotEmpty)
              Transform.translate(
                offset: const Offset(0, -6),
                child: _ReactionChip(reactions: reactions),
              ),
            if (showMeta)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isStarred)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Icon(Icons.star_rounded, size: 12, color: muted),
                      ),
                    if (isEdited && !isDeleted)
                      Text('edited  ',
                          style: theme.labelSmall
                              ?.copyWith(fontSize: 11, color: muted)),
                    Text(
                      DateFormatter.clock(time),
                      style:
                          theme.labelSmall?.copyWith(fontSize: 11, color: muted),
                    ),
                    if (ticks != null) ...[
                      const SizedBox(width: 4),
                      _Ticks(ticks!),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Ticks extends StatelessWidget {
  const _Ticks(this.state);
  final BubbleTicks state;

  @override
  Widget build(BuildContext context) {
    return Icon(
      state == BubbleTicks.sent ? Icons.done_rounded : Icons.done_all_rounded,
      size: 15,
      color: state == BubbleTicks.seen
          ? AppColors.lavenderDark
          : context.palette.textSecondary,
    );
  }
}

class _ReplyPreview extends StatelessWidget {
  const _ReplyPreview({required this.author, required this.text});
  final String author;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: palette.textPrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: AppColors.lavenderDark,
                borderRadius: BorderRadius.horizontal(left: Radius.circular(10)),
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(author,
                        style: theme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800, color: AppColors.lavenderDark)),
                    Text(text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.bodySmall),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReactionChip extends StatelessWidget {
  const _ReactionChip({required this.reactions});
  final List<String> reactions;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final unique = reactions.toSet().toList();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border.withValues(alpha: 0.6)),
      ),
      child: Text(
        reactions.length > 1 ? '${unique.join()} ${reactions.length}' : unique.join(),
        style: const TextStyle(fontSize: 14),
      ),
    );
  }
}

Color _senderColor(String name) {
  const colors = [
    AppColors.lavenderDark,
    AppColors.tanDark,
    Color(0xFF9C6B8E),
    Color(0xFF6E8A6B),
  ];
  return colors[name.codeUnits.fold<int>(0, (a, b) => a + b) % colors.length];
}

final _mentionPattern = RegExp(r'@\w+');

/// Text with the searched word highlighted and @mentions coloured.
List<InlineSpan> _spans(
  String text,
  String query,
  bool current,
  TextStyle? base, {
  bool mentions = false,
}) {
  if (!mentions) return _searchSpans(text, query, current, base);

  final spans = <InlineSpan>[];
  var start = 0;
  for (final m in _mentionPattern.allMatches(text)) {
    if (m.start > start) {
      spans.addAll(_searchSpans(text.substring(start, m.start), query, current, base));
    }
    spans.add(TextSpan(
      text: m.group(0),
      style: base?.copyWith(color: AppColors.lavenderDark, fontWeight: FontWeight.w800),
    ));
    start = m.end;
  }
  if (start < text.length) {
    spans.addAll(_searchSpans(text.substring(start), query, current, base));
  }
  return spans;
}

List<InlineSpan> _searchSpans(String text, String query, bool current, TextStyle? base) {
  if (query.isEmpty) return [TextSpan(text: text, style: base)];
  final lower = text.toLowerCase();
  final q = query.toLowerCase();
  final spans = <InlineSpan>[];
  var start = 0;
  while (true) {
    final i = lower.indexOf(q, start);
    if (i < 0) break;
    if (i > start) spans.add(TextSpan(text: text.substring(start, i), style: base));
    spans.add(TextSpan(
      text: text.substring(i, i + q.length),
      style: base?.copyWith(
        backgroundColor: current
            ? AppColors.lavenderDark.withValues(alpha: 0.55)
            : AppColors.tan.withValues(alpha: 0.7),
        fontWeight: FontWeight.w700,
      ),
    ));
    start = i + q.length;
  }
  if (start < text.length) spans.add(TextSpan(text: text.substring(start), style: base));
  return spans;
}
