import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:namma_chat/features/puzzles/domain/usecases/puzzle_usecases.dart';
import 'package:namma_chat/features/spaces/presentation/widgets/spaces_widgets.dart';
import 'package:namma_chat/injection_container.dart';

/// Opens a chat picker sheet and launches the 3-step Create Puzzle wizard.
Future<void> showPuzzleChatPicker(BuildContext context) async {
  final chats = context.read<ChatListBloc>().state.conversations;
  if (chats.isEmpty) return;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Send puzzle to...',
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: chats.length,
                itemBuilder: (_, i) {
                  final c = chats[i];
                  return ListTile(
                    leading: AppAvatar(name: c.name, size: 38),
                    title: Text(
                      c.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      context.push(
                        '/puzzle/create?chatId=${c.id}&group=${c.isGroup ? 1 : 0}',
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class PuzzleHistoryView extends StatefulWidget {
  const PuzzleHistoryView({super.key});

  @override
  State<PuzzleHistoryView> createState() => _PuzzleHistoryViewState();
}

class _PuzzleHistoryViewState extends State<PuzzleHistoryView> {
  bool _loading = true;
  PuzzleStats _stats = const PuzzleStats();
  List<PuzzleHistoryItem> _items = const [];
  String _tabId = 'received';
  final Map<PuzzleType, PuzzleDifficulty> _selectedDiff = {
    for (final t in PuzzleType.values) t: PuzzleDifficulty.easy,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final statsRes = await sl<GetPuzzleStats>()(NoParams());
    final histRes = await sl<GetPuzzleHistory>()(NoParams());
    if (!mounted) return;
    setState(() {
      statsRes.fold((_) {}, (s) => _stats = s);
      histRes.fold((_) {}, (h) => _items = h);
      _loading = false;
    });
  }

  String _fmtBest(int? sec) {
    if (sec == null) return '-';
    return '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';
  }

  PuzzleType get _dailyType {
    final day = DateTime.now().difference(DateTime(2026)).inDays;
    return PuzzleType.values[day.abs() % PuzzleType.values.length];
  }

  Future<void> _playPractice(PuzzleType type, PuzzleDifficulty diff,
      {bool daily = false}) async {
    final prefix = daily ? 'daily' : 'practice';
    await context.push('/puzzle/solve/${prefix}_${type.name}?chatId=${diff.name}');
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final p = context.palette;
    final received = _items.where((i) => !i.isMe).toList();
    final sent = _items.where((i) => i.isMe).toList();
    final activeList = _tabId == 'received' ? received : sent;
    final dailyType = _dailyType;

    const allBadges = [
      ('First solve', 'Solve your very first puzzle.'),
      ('Speedster <30s', 'Solve any puzzle in under 30 seconds.'),
      ('Brainy x10', 'Solve 10 puzzles total.'),
      ('Hard-mode hero', 'Solve a Hard or Expert puzzle.'),
      ('Group hero', 'Be the first to unlock a group puzzle.'),
    ];

    const playCards = [
      (PuzzleType.word, Icons.spellcheck_rounded, 'Word', 'Guess the hidden word'),
      (PuzzleType.emoji, Icons.emoji_emotions_outlined, 'Emoji', 'Decode the emoji clue'),
      (PuzzleType.number, Icons.pin_outlined, 'Number', 'Crack the digit code'),
      (PuzzleType.memory, Icons.grid_view_rounded, 'Memory', 'Match card pairs'),
      (PuzzleType.jigsaw, Icons.extension_outlined, 'Jigsaw', 'Order the grid tiles'),
    ];

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          context.isCompact ? 176 : 96,
        ),
        children: [
          // Hero stats card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.lavender, AppColors.lavenderDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 68,
                      height: 68,
                      child: CircularProgressIndicator(
                        value: _stats.levelXp / 200,
                        strokeWidth: 6,
                        backgroundColor:
                            AppColors.cream.withValues(alpha: 0.25),
                        color: AppColors.cream,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Lv ${_stats.level}',
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '${_stats.levelXp}/200',
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.8),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _HeroStat('Solved', '${_stats.solvedCount}'),
                      _HeroStat('Best', _fmtBest(_stats.bestTimeSeconds)),
                      _HeroStat('🔥 Streak', '${_stats.streak}'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Badge row
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: allBadges.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final b = allBadges[i];
                final earned = _stats.badges.contains(b.$1);
                return GestureDetector(
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    showDragHandle: true,
                    backgroundColor: p.surface,
                    builder: (ctx) => SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '🏅 ${b.$1}',
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'How to earn: ${b.$2}',
                              style: TextStyle(color: p.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  child: Opacity(
                    opacity: earned ? 1 : 0.42,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: earned ? AppColors.lavenderLight : p.surfaceAlt,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            earned
                                ? Icons.workspace_premium_rounded
                                : Icons.lock_outline_rounded,
                            size: 15,
                            color: AppColors.lavenderDark,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            b.$1,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // Daily puzzle hero card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.creamDark,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.tan.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: _stats.doneDailyToday
                        ? AppColors.online
                        : AppColors.lavenderDark,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _stats.doneDailyToday
                        ? Icons.check_rounded
                        : Icons.wb_sunny_outlined,
                    color: AppColors.cream,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Daily puzzle',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        _stats.doneDailyToday
                            ? 'Completed today • 🔥 ${_stats.streak} streak'
                            : 'Today: ${dailyType.name.toUpperCase()} • Earn bonus XP',
                        style: const TextStyle(
                          color: AppColors.inkSoft,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () => _playPractice(
                    dailyType,
                    PuzzleDifficulty.medium,
                    daily: true,
                  ),
                  child: Text(_stats.doneDailyToday ? 'Replay' : 'Play'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Play now carousel
          const SectionHeader(title: 'Play now'),
          const SizedBox(height: 8),
          SizedBox(
            height: 154,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: playCards.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final c = playCards[i];
                final selDiff = _selectedDiff[c.$1] ?? PuzzleDifficulty.easy;
                return Container(
                  width: 210,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.lavenderLight,
                            child: Icon(
                              c.$2,
                              size: 18,
                              color: AppColors.lavenderDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              c.$3,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        c.$4,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          for (final d in const [
                            PuzzleDifficulty.easy,
                            PuzzleDifficulty.medium,
                            PuzzleDifficulty.hard,
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedDiff[c.$1] = d),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selDiff == d
                                        ? AppColors.creamDark
                                        : p.surfaceAlt,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    d.name[0].toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: selDiff == d
                                          ? AppColors.ink
                                          : p.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const Spacer(),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              minimumSize: const Size(0, 30),
                            ),
                            onPressed: () => _playPractice(c.$1, selDiff),
                            child: const Text(
                              'Play',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Received / Sent pill tabs
          SpacesTabBar(
            items: [
              SpacesTabItem(
                id: 'received',
                title: 'Received (${received.length})',
                icon: Icons.inbox_outlined,
              ),
              SpacesTabItem(
                id: 'sent',
                title: 'Sent (${sent.length})',
                icon: Icons.send_outlined,
              ),
            ],
            selectedId: _tabId,
            onChanged: (id) => setState(() => _tabId = id),
          ),
          const SizedBox(height: 12),

          if (activeList.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                children: [
                  EmptyState(
                    icon: Icons.extension_outlined,
                    title: _tabId == 'received'
                        ? 'No puzzles received'
                        : 'No puzzles sent',
                    message: 'Lock a message behind a puzzle in any chat.',
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Send a puzzle',
                    onPressed: () => showPuzzleChatPicker(context),
                  ),
                ],
              ),
            )
          else
            for (final item in activeList) _buildHistoryCard(context, item, p),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(
    BuildContext context,
    PuzzleHistoryItem item,
    dynamic p,
  ) {
    final status = item.payload.stateFor('me').status;
    final (String label, Color color) = item.isMe
        ? (
            item.payload.solvedBy != null
                ? 'Solved by ${item.payload.solvedBy}'
                : 'Waiting',
            item.payload.solvedBy != null
                ? AppColors.online
                : AppColors.lavenderDark,
          )
        : switch (status) {
            PuzzleSolveStatus.locked => ('Locked', AppColors.lavenderDark),
            PuzzleSolveStatus.solved => (
                item.payload.stateFor('me').bestTimeSeconds != null
                    ? 'Solved in ${_fmtBest(item.payload.stateFor('me').bestTimeSeconds)}'
                    : 'Solved',
                AppColors.online,
              ),
            PuzzleSolveStatus.failed => ('Failed', AppColors.error),
          };

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: AppColors.lavenderLight,
          child: Icon(
            _typeIcon(item.payload.config.type),
            color: AppColors.lavenderDark,
          ),
        ),
        title: Text(
          item.isMe
              ? 'To ${item.conversationName}'
              : 'Puzzle from ${item.senderName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              TypeChip(
                icon: _typeIcon(item.payload.config.type),
                label: item.payload.config.type.name,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              Text(
                DateFormatter.chatTime(item.time),
                style: TextStyle(fontSize: 11, color: p.textSecondary),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => openChat(
          context,
          item.conversationId,
          messageId: item.messageId,
        ),
      ),
    );
  }

  IconData _typeIcon(PuzzleType t) => switch (t) {
        PuzzleType.word => Icons.spellcheck_rounded,
        PuzzleType.emoji => Icons.emoji_emotions_outlined,
        PuzzleType.number => Icons.pin_outlined,
        PuzzleType.memory => Icons.grid_view_rounded,
        PuzzleType.jigsaw => Icons.extension_outlined,
      };
}

class _HeroStat extends StatelessWidget {
  const _HeroStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.cream,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: AppColors.cream.withValues(alpha: 0.8),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
