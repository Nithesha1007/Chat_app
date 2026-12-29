import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

class ChallengeBubbleView extends StatefulWidget {
  const ChallengeBubbleView({
    super.key,
    required this.challenge,
    required this.onTapFast,
  });

  final ChallengeData challenge;
  final ValueChanged<int> onTapFast;

  @override
  State<ChallengeBubbleView> createState() => _ChallengeBubbleViewState();
}

class _ChallengeBubbleViewState extends State<ChallengeBubbleView> {
  Timer? _timer;
  int _countdown = 3;
  DateTime? _goTime;

  @override
  void initState() {
    super.initState();
    final elapsed = DateTime.now().difference(widget.challenge.createdAt);
    if (elapsed.inSeconds >= 3) {
      _countdown = 0;
      _goTime = widget.challenge.createdAt.add(const Duration(seconds: 3));
    } else {
      _countdown = 3 - elapsed.inSeconds;
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          _countdown--;
          if (_countdown <= 0) {
            _countdown = 0;
            _goTime = DateTime.now();
            t.cancel();
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final myEntry =
        widget.challenge.entries.where((e) => e.user == 'me').firstOrNull;
    final sorted = [...widget.challenge.entries]
      ..sort((a, b) => a.reactionMs.compareTo(b.reactionMs));

    return SizedBox(
      width: 230,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_rounded,
                  size: 16, color: AppColors.lavenderDark),
              const SizedBox(width: 4),
              const Expanded(
                child: Text(
                  'Reaction challenge',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              if (_countdown > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.lavenderDark,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$_countdown',
                    style: const TextStyle(
                      color: AppColors.cream,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (myEntry == null)
            GestureDetector(
              onTap: _countdown > 0
                  ? null
                  : () {
                      HapticFeedback.mediumImpact();
                      final ms = _goTime == null
                          ? 450
                          : DateTime.now()
                              .difference(_goTime!)
                              .inMilliseconds
                              .clamp(120, 9999);
                      widget.onTapFast(ms);
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _countdown > 0
                      ? p.surface.withValues(alpha: 0.6)
                      : AppColors.lavenderDark,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      widget.challenge.emoji,
                      style: const TextStyle(fontSize: 32),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _countdown > 0 ? 'Get ready... $_countdown' : 'TAP NOW!',
                      style: TextStyle(
                        color: _countdown > 0
                            ? p.textSecondary
                            : AppColors.cream,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (sorted.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (int i = 0; i < sorted.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  children: [
                    Text(
                      '${i + 1}.',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: i == 0 ? AppColors.lavenderDark : p.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        sorted[i].user == 'me' ? 'You' : sorted[i].user,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: sorted[i].user == 'me'
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    Text(
                      '${sorted[i].reactionMs} ms',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
