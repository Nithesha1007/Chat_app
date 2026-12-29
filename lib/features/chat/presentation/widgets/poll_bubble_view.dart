import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

class PollBubbleView extends StatelessWidget {
  const PollBubbleView({
    super.key,
    required this.poll,
    required this.onVote,
  });

  final PollData poll;
  final ValueChanged<String> onVote;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = poll.totalVotes;

    return SizedBox(
      width: 240,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.poll_outlined,
                  size: 16, color: AppColors.lavenderDark),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  poll.question,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            poll.multipleAnswers ? 'Select one or more' : 'Select one',
            style: TextStyle(fontSize: 11, color: p.textSecondary),
          ),
          const SizedBox(height: 10),
          for (final opt in poll.options) ...[
            _OptionRow(
              option: opt,
              voters: poll.votes[opt.id] ?? const [],
              totalVotes: total,
              onTap: () {
                HapticFeedback.selectionClick();
                onVote(opt.id);
              },
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 2),
          Text(
            total == 1 ? '1 vote' : '$total votes',
            style: TextStyle(
              fontSize: 11,
              color: p.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.voters,
    required this.totalVotes,
    required this.onTap,
  });

  final PollOption option;
  final List<String> voters;
  final int totalVotes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final votedByMe = voters.contains('me');
    final fraction = totalVotes == 0 ? 0.0 : voters.length / totalVotes;
    final pct = (fraction * 100).round();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: votedByMe ? AppColors.lavenderDark : p.border,
            width: votedByMe ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOut,
                  tween: Tween(begin: 0, end: fraction),
                  builder: (_, val, __) => FractionallySizedBox(
                    widthFactor: val.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: Container(
                      color: AppColors.lavender.withValues(
                        alpha: votedByMe ? 0.45 : 0.25,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    votedByMe
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 16,
                    color: votedByMe ? AppColors.lavenderDark : p.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  if (option.emoji != null) ...[
                    Text(option.emoji!, style: const TextStyle(fontSize: 15)),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      option.text,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            votedByMe ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.textSecondary,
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
