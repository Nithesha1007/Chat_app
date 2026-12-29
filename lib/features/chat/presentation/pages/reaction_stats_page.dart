import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/injection_container.dart';

class ReactionStatsPage extends StatefulWidget {
  const ReactionStatsPage({
    super.key,
    required this.conversationId,
    this.isGroup = false,
  });

  final String conversationId;
  final bool isGroup;

  @override
  State<ReactionStatsPage> createState() => _ReactionStatsPageState();
}

class _ReactionStatsPageState extends State<ReactionStatsPage> {
  bool _loading = true;
  List<MessageEntity> _messages = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await sl<GetMessages>()(IdParams(widget.conversationId));
    if (!mounted) return;
    res.fold(
      (_) => setState(() => _loading = false),
      (list) => setState(() {
        _messages = list;
        _loading = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    // Aggregate stats
    MessageEntity? topMsg;
    int topMsgCount = 0;
    final emojiCounts = <String, int>{};
    final userCounts = <String, int>{};
    int myTotal = 0;

    for (final m in _messages) {
      if (m.isDeleted) continue;
      final count = m.reactions.length +
          m.voiceReactions.length +
          m.doodleReactions.length;
      if (count > topMsgCount) {
        topMsgCount = count;
        topMsg = m;
      }
      for (final e in m.reactions.entries) {
        emojiCounts[e.value] = (emojiCounts[e.value] ?? 0) + 1;
        userCounts[e.key] = (userCounts[e.key] ?? 0) + 1;
        if (e.key == 'me') myTotal++;
      }
      for (final v in m.voiceReactions) {
        userCounts[v.user] = (userCounts[v.user] ?? 0) + 1;
        if (v.user == 'me') myTotal++;
      }
      for (final d in m.doodleReactions) {
        userCounts[d.user] = (userCounts[d.user] ?? 0) + 1;
        if (d.user == 'me') myTotal++;
      }
    }

    final topEmojis = emojiCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5 = topEmojis.take(5).toList();
    final maxEmoji = top5.isEmpty ? 1 : top5.first.value;

    final perPerson = userCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxPerson = perPerson.isEmpty ? 1 : perPerson.first.value;

    return DarkHeaderScaffold(
      title: 'Reaction stats',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 720,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (topMsgCount == 0)
                ? const EmptyState(
                    icon: Icons.emoji_emotions_outlined,
                    title: 'No reactions yet',
                    message: 'React to messages to see stats here.',
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _StatCard(
                        title: 'My total reactions',
                        child: Text(
                          '$myTotal',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.lavenderDark,
                              ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (topMsg != null) ...[
                        _StatCard(
                          title: 'Most reacted message ($topMsgCount)',
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              topMsg.previewText,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () {
                              final msgId = topMsg!.id;
                              context.pop();
                              openChat(
                                context,
                                widget.conversationId,
                                messageId: msgId,
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (top5.isNotEmpty) ...[
                        _StatCard(
                          title: 'Top 5 emojis',
                          child: Column(
                            children: [
                              for (final e in top5)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 34,
                                        child: _EmojiOrSticker(e.key),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: e.value / maxEmoji,
                                            minHeight: 10,
                                            backgroundColor: p.surfaceAlt,
                                            color: AppColors.lavenderDark,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        '${e.value}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (widget.isGroup && perPerson.isNotEmpty)
                        _StatCard(
                          title: 'By person',
                          child: Column(
                            children: [
                              for (final u in perPerson)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 86,
                                        child: Text(
                                          u.key == 'me' ? 'You' : u.key,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: u.value / maxPerson,
                                            minHeight: 10,
                                            backgroundColor: p.surfaceAlt,
                                            color: AppColors.tanDark,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        '${u.value}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: p.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _EmojiOrSticker extends StatelessWidget {
  const _EmojiOrSticker(this.glyph);
  final String glyph;

  @override
  Widget build(BuildContext context) {
    if (glyph.startsWith('sticker:')) {
      final path = glyph.substring('sticker:'.length);
      if (File(path).existsSync()) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.file(File(path), width: 24, height: 24, fit: BoxFit.cover),
        );
      }
      return const Icon(Icons.broken_image_outlined, size: 20);
    }
    return Text(glyph, style: const TextStyle(fontSize: 22));
  }
}
