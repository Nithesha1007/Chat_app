import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/reaction_burst.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:namma_chat/features/puzzles/domain/repositories/puzzle_repository.dart';
import 'package:namma_chat/features/puzzles/domain/usecases/puzzle_usecases.dart';
import 'package:namma_chat/injection_container.dart';

class PuzzleSolverPage extends StatefulWidget {
  const PuzzleSolverPage({
    super.key,
    required this.messageId,
    required this.chatId,
  });

  final String messageId;
  final String chatId;

  @override
  State<PuzzleSolverPage> createState() => _PuzzleSolverPageState();
}

class _PuzzleSolverPageState extends State<PuzzleSolverPage> {
  bool _loading = true;
  PuzzlePayload? _payload;
  Timer? _timer;
  int _elapsed = 0;
  int _hintsUsed = 0;
  int _wrongAttempts = 0;
  String? _shownHint;
  bool _finished = false;

  // Word / Number / Emoji state
  String _typed = '';
  final _emojiInputCtrl = TextEditingController();
  bool _shake = false;

  // Memory state
  late List<String> _cards = [];
  final Set<int> _matched = {};
  final List<int> _flipped = [];
  int _moves = 0;

  // Jigsaw state
  late List<int> _tiles = [];
  int? _selectedTile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _emojiInputCtrl.dispose();
    super.dispose();
  }

  bool get _isPractice =>
      widget.messageId.startsWith('practice_') ||
      widget.messageId.startsWith('daily_');

  bool get _isDaily => widget.messageId.startsWith('daily_');

  Future<void> _load() async {
    if (_isPractice) {
      final typeName = widget.messageId.split('_').last;
      final type = PuzzleType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => PuzzleType.word,
      );
      final diff = PuzzleDifficulty.values.firstWhere(
        (d) => d.name == widget.chatId,
        orElse: () => PuzzleDifficulty.easy,
      );
      final p = PuzzlePayload(
        config: PuzzleConfig.defaults(
          type: type,
          difficulty: diff,
          hint: switch (type) {
            PuzzleType.word => 'Our app name prefix!',
            PuzzleType.emoji => 'Warm drink on a rainy day',
            PuzzleType.number => 'First four odd digits',
            PuzzleType.memory => 'Match pairs with fewest moves',
            PuzzleType.jigsaw => 'Order tiles 1 to ${diff == PuzzleDifficulty.easy ? 9 : 16}',
          },
          answer: switch (type) {
            PuzzleType.word => 'NAMMA',
            PuzzleType.emoji => 'chai',
            PuzzleType.number => '1357',
            _ => null,
          },
          pairs: type == PuzzleType.emoji ? const ['☕', '🌧️'] : const [],
        ),
        content: const LockedContent(text: 'Practice complete!'),
      );
      _setupBoard(p.config);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || _finished) return;
        setState(() => _elapsed++);
        final limit = p.config.timeLimitSeconds;
        if (limit != null && _elapsed >= limit) {
          _onTimeUp();
        }
      });
      setState(() {
        _payload = p;
        _loading = false;
      });
      return;
    }

    final res = await sl<PuzzleRepository>().getPuzzleMessage(
      conversationId: widget.chatId,
      messageId: widget.messageId,
    );
    if (!mounted) return;
    res.fold(
      (_) => setState(() => _loading = false),
      (msg) {
        final p = msg?.puzzle;
        if (p != null) {
          _hintsUsed = p.stateFor('me').hintsUsed;
          _setupBoard(p.config);
          _timer = Timer.periodic(const Duration(seconds: 1), (_) {
            if (!mounted || _finished) return;
            setState(() => _elapsed++);
            final limit = p.config.timeLimitSeconds;
            if (limit != null && _elapsed >= limit) {
              _onTimeUp();
            }
          });
        }
        setState(() {
          _payload = p;
          _loading = false;
        });
      },
    );
  }

  void _setupBoard(PuzzleConfig cfg) {
    if (cfg.type == PuzzleType.memory) {
      _cards = [...cfg.pairs, ...cfg.pairs]..shuffle(math.Random());
    } else if (cfg.type == PuzzleType.jigsaw) {
      final total = cfg.gridSize * cfg.gridSize;
      _tiles = List.generate(total, (i) => i)..shuffle(math.Random());
    }
  }

  Future<void> _onWrongAttempt() async {
    HapticFeedback.heavyImpact();
    setState(() {
      _wrongAttempts++;
      _shake = true;
    });
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (mounted) setState(() => _shake = false);
    final maxA = _payload?.config.maxAttempts ?? 5;
    if (_wrongAttempts >= maxA) {
      await _onFailed('Out of attempts');
    }
  }

  Future<void> _onTimeUp() => _onFailed('Time is up!');

  Future<void> _onFailed(String reason) async {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    await sl<PuzzleRepository>().failPuzzle(
      conversationId: widget.chatId,
      messageId: widget.messageId,
      hintsUsed: _hintsUsed,
      wrongAttempts: _wrongAttempts,
    );
    if (!mounted) return;
    await showAdaptiveDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Puzzle failed'),
        content: Text(reason),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.pop(false);
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _onSolved() async {
    if (_finished) return;
    _finished = true;
    _timer?.cancel();
    HapticFeedback.mediumImpact();
    final res = _isPractice
        ? await sl<PuzzleRepository>().recordPracticeSolve(
            difficulty: _payload!.config.difficulty,
            elapsedSeconds: _elapsed,
            hintsUsed: _hintsUsed,
            wrongAttempts: _wrongAttempts,
            isDaily: _isDaily,
          )
        : await sl<SolvePuzzle>()(
            SolvePuzzleParams(
              conversationId: widget.chatId,
              messageId: widget.messageId,
              elapsedSeconds: _elapsed,
              hintsUsed: _hintsUsed,
              wrongAttempts: _wrongAttempts,
            ),
          );
    if (!mounted) return;
    res.fold(
      (_) => context.pop(true),
      (outcome) async {
        await showModalBottomSheet<void>(
          context: context,
          isDismissible: false,
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          builder: (ctx) => Stack(
            children: [
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🎉', style: TextStyle(fontSize: 44)),
                      const SizedBox(height: 8),
                      const Text(
                        'Puzzle Solved!',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: outcome.score),
                        duration: const Duration(milliseconds: 650),
                        builder: (_, val, __) => Text(
                          'Time: ${_elapsed}s  •  Score: $val  •  +${outcome.score ~/ 10} XP',
                          style: const TextStyle(
                            color: AppColors.inkSoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (outcome.newBadges.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final b in outcome.newBadges)
                              Chip(
                                label: Text('🏅 $b'),
                                backgroundColor: AppColors.lavenderLight,
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            context.pop(true);
                          },
                          child: Text(
                            _isPractice ? 'Done' : 'Reveal message',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: ReactionBurstOverlay(
                  glyph: '🎉',
                  onDone: () {},
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _useHint() async {
    final res = await sl<RequestHint>()(
      RequestHintParams(widget.chatId, widget.messageId),
    );
    if (!mounted) return;
    res.fold(
      (_) {},
      (hint) {
        if (hint == null) {
          AppSnackBar.show(context, 'No hints left', isError: true);
        } else {
          setState(() {
            _hintsUsed++;
            _shownHint = hint;
          });
        }
      },
    );
  }

  Future<void> _confirmClose() async {
    final ok = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Leave puzzle?'),
        content: const Text('Your progress will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) context.pop(false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _payload == null) {
      return const Scaffold(
        backgroundColor: AppColors.ink,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final cfg = _payload!.config;
    final limit = cfg.timeLimitSeconds;
    final remaining = limit == null ? null : math.max(0, limit - _elapsed);
    final hintsLeft = math.max(0, cfg.maxHints - _hintsUsed);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmClose();
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.ink, AppColors.lavenderDark],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded,
                            color: AppColors.cream),
                        onPressed: _confirmClose,
                      ),
                      const Spacer(),
                      if (remaining != null)
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: CircularProgressIndicator(
                                value: remaining / limit!,
                                strokeWidth: 4,
                                backgroundColor:
                                    AppColors.cream.withValues(alpha: 0.2),
                                color: AppColors.lavender,
                              ),
                            ),
                            Text(
                              '$remaining',
                              style: const TextStyle(
                                color: AppColors.cream,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          '${_elapsed}s',
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: hintsLeft > 0 ? _useHint : null,
                        icon: const Icon(Icons.lightbulb_outline_rounded,
                            color: AppColors.cream, size: 18),
                        label: Text(
                          'Hint ($hintsLeft)',
                          style: const TextStyle(color: AppColors.cream),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_shownHint != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.cream.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'Hint: $_shownHint',
                      style: const TextStyle(color: AppColors.cream),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _buildSolver(cfg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSolver(PuzzleConfig cfg) {
    switch (cfg.type) {
      case PuzzleType.word:
        return _buildWordSolver(cfg);
      case PuzzleType.emoji:
        return _buildEmojiSolver(cfg);
      case PuzzleType.number:
        return _buildNumberSolver(cfg);
      case PuzzleType.memory:
        return _buildMemorySolver(cfg);
      case PuzzleType.jigsaw:
        return _buildJigsawSolver(cfg);
    }
  }

  Widget _buildWordSolver(PuzzleConfig cfg) {
    final target = (cfg.answer ?? 'NAMMA').toUpperCase();
    const rows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Guess the secret word',
          style: TextStyle(
              color: AppColors.cream, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text(
          'Attempts: $_wrongAttempts / ${cfg.maxAttempts}',
          style: TextStyle(color: AppColors.cream.withValues(alpha: 0.7)),
        ),
        const SizedBox(height: 22),
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          transform: Matrix4.translationValues(_shake ? 10 : 0, 0, 0),
          child: Wrap(
            spacing: 8,
            children: List.generate(target.length, (i) {
              final ch = i < _typed.length ? _typed[i] : '';
              return Container(
                width: 36,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.cream.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.lavender),
                ),
                child: Text(
                  ch,
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              );
            }),
          ),
        ),
        const Spacer(),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final ch in row.split(''))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: InkWell(
                      onTap: () {
                        if (_typed.length < target.length) {
                          setState(() => _typed += ch);
                        }
                      },
                      child: Container(
                        width: 30,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.cream.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ch,
                          style: const TextStyle(
                            color: AppColors.cream,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton(
              onPressed: _typed.isEmpty
                  ? null
                  : () => setState(
                      () => _typed = _typed.substring(0, _typed.length - 1)),
              child: const Text('Delete', style: TextStyle(color: AppColors.cream)),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: _typed.length == target.length
                  ? () {
                      if (_typed == target) {
                        _onSolved();
                      } else {
                        setState(() => _typed = '');
                        _onWrongAttempt();
                      }
                    }
                  : null,
              child: const Text('Check'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmojiSolver(PuzzleConfig cfg) {
    final target = (cfg.answer ?? '').trim().toLowerCase();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Decode the emoji clue',
          style: TextStyle(
              color: AppColors.cream, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        Text(
          cfg.pairs.join('  '),
          style: const TextStyle(fontSize: 44),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _emojiInputCtrl,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.cream,
            hintText: 'Type your answer',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            if (_emojiInputCtrl.text.trim().toLowerCase() == target) {
              _onSolved();
            } else {
              _onWrongAttempt();
            }
          },
          child: const Text('Submit'),
        ),
      ],
    );
  }

  Widget _buildNumberSolver(PuzzleConfig cfg) {
    final target = (cfg.answer ?? '2026').trim();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Enter the number code',
          style: TextStyle(
              color: AppColors.cream, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          children: List.generate(target.length, (i) {
            final ch = i < _typed.length ? _typed[i] : '•';
            return Container(
              width: 44,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.cream.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.lavender),
              ),
              child: Text(
                ch,
                style: const TextStyle(
                  color: AppColors.cream,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: 240,
          child: GridView.count(
            shrinkWrap: true,
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.4,
            children: [
              for (int i = 1; i <= 9; i++) _numKey('$i', target),
              _actionKey(Icons.backspace_outlined, () {
                if (_typed.isNotEmpty) {
                  setState(
                      () => _typed = _typed.substring(0, _typed.length - 1));
                }
              }),
              _numKey('0', target),
              _actionKey(Icons.check_rounded, () {
                if (_typed == target) {
                  _onSolved();
                } else {
                  setState(() => _typed = '');
                  _onWrongAttempt();
                }
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _numKey(String d, String target) => InkWell(
        onTap: () {
          if (_typed.length < target.length) {
            setState(() => _typed += d);
          }
        },
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.cream.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            d,
            style: const TextStyle(
              color: AppColors.cream,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );

  Widget _actionKey(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.lavender.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: AppColors.cream),
        ),
      );

  Widget _buildMemorySolver(PuzzleConfig cfg) {
    final cols = _cards.length <= 6 ? 3 : 4;
    return Column(
      children: [
        Text(
          'Moves: $_moves',
          style: const TextStyle(
              color: AppColors.cream, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: GridView.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: _cards.length,
            itemBuilder: (_, i) {
              final revealed = _matched.contains(i) || _flipped.contains(i);
              return GestureDetector(
                onTap: () async {
                  if (revealed || _flipped.length >= 2) return;
                  setState(() => _flipped.add(i));
                  if (_flipped.length == 2) {
                    _moves++;
                    final a = _flipped[0];
                    final b = _flipped[1];
                    if (_cards[a] == _cards[b]) {
                      setState(() {
                        _matched.addAll([a, b]);
                        _flipped.clear();
                      });
                      if (_matched.length == _cards.length) {
                        _onSolved();
                      }
                    } else {
                      await Future<void>.delayed(
                          const Duration(milliseconds: 650));
                      if (mounted) setState(() => _flipped.clear());
                    }
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: revealed
                        ? AppColors.cream
                        : AppColors.cream.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.lavender),
                  ),
                  child: Text(
                    revealed ? _cards[i] : '?',
                    style: TextStyle(
                      fontSize: 30,
                      color: revealed ? AppColors.ink : AppColors.cream,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildJigsawSolver(PuzzleConfig cfg) {
    final n = cfg.gridSize;
    final path = cfg.imagePath;
    final hasFile = path != null && File(path).existsSync();

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Tap two tiles to swap',
              style: TextStyle(color: AppColors.cream, fontWeight: FontWeight.w600),
            ),
            if (hasFile)
              TextButton.icon(
                onPressed: () {
                  showAdaptiveDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog.adaptive(
                      title: const Text('Target image'),
                      content: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(path),
                          height: 180,
                          fit: BoxFit.cover,
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(
                  Icons.visibility_outlined,
                  color: AppColors.cream,
                  size: 18,
                ),
                label: const Text(
                  'Preview',
                  style: TextStyle(color: AppColors.cream),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 1,
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: n,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
            ),
            itemCount: _tiles.length,
            itemBuilder: (_, idx) {
              final tileIndex = _tiles[idx];
              final row = tileIndex ~/ n;
              final col = tileIndex % n;
              final selected = _selectedTile == idx;
              return GestureDetector(
                onTap: () {
                  if (_selectedTile == null) {
                    setState(() => _selectedTile = idx);
                  } else {
                    final a = _selectedTile!;
                    setState(() {
                      final tmp = _tiles[a];
                      _tiles[a] = _tiles[idx];
                      _tiles[idx] = tmp;
                      _selectedTile = null;
                    });
                    if (_tiles.asMap().entries.every((e) => e.key == e.value)) {
                      _onSolved();
                    }
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    border: selected
                        ? Border.all(color: AppColors.lavender, width: 3)
                        : null,
                  ),
                  child: hasFile
                      ? ClipRect(
                          child: FractionallySizedBox(
                            widthFactor: n.toDouble(),
                            heightFactor: n.toDouble(),
                            alignment: Alignment(
                              n == 1 ? 0 : -1 + 2 * col / (n - 1),
                              n == 1 ? 0 : -1 + 2 * row / (n - 1),
                            ),
                            child: Image.file(File(path), fit: BoxFit.cover),
                          ),
                        )
                      : Container(
                          alignment: Alignment.center,
                          color: tileIndex.isEven
                              ? AppColors.lavenderLight
                              : AppColors.creamDark,
                          child: Text(
                            '${tileIndex + 1}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
