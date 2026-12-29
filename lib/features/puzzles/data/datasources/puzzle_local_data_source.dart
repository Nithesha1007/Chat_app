import 'dart:convert';
import 'dart:math' as math;

import 'package:namma_chat/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/puzzles/data/models/puzzle_model.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:namma_chat/features/puzzles/domain/repositories/puzzle_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class PuzzleDataSource {
  Future<MessageEntity> createPuzzleMessage({
    required String conversationId,
    required PuzzlePayload payload,
  });

  Future<MessageEntity?> getPuzzleMessage(String conversationId, String messageId);

  Future<SolvePuzzleOutcome> solvePuzzle({
    required String conversationId,
    required String messageId,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
  });

  Future<PuzzlePayload> failPuzzle({
    required String conversationId,
    required String messageId,
    required int hintsUsed,
    required int wrongAttempts,
  });

  Future<String?> requestHint(String conversationId, String messageId);

  Future<List<PuzzleHistoryItem>> getPuzzleHistory();

  Future<PuzzleStats> getPuzzleStats();

  Future<SolvePuzzleOutcome> recordPracticeSolve({
    required PuzzleDifficulty difficulty,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
    bool isDaily = false,
  });
}

/// For now the lock is a UI gate (content is never rendered while locked);
/// with Firebase, verification and content release move to the server.
class PuzzleLocalDataSourceImpl implements PuzzleDataSource {
  PuzzleLocalDataSourceImpl(this._prefs, this._chat);

  final SharedPreferences _prefs;
  final ChatDataSource _chat;

  static const _statsKey = 'puzzle_stats_v1';

  @override
  Future<MessageEntity> createPuzzleMessage({
    required String conversationId,
    required PuzzlePayload payload,
  }) {
    return _chat.sendMessage(
      conversationId: conversationId,
      text: '',
      isMe: true,
      attachment: AttachmentData(
        type: MessageType.puzzle,
        path: '',
        puzzle: payload,
      ),
    );
  }

  @override
  Future<MessageEntity?> getPuzzleMessage(
    String conversationId,
    String messageId,
  ) async {
    final msgs = await _chat.getMessages(conversationId);
    return msgs.where((m) => m.id == messageId).firstOrNull;
  }

  @override
  Future<SolvePuzzleOutcome> solvePuzzle({
    required String conversationId,
    required String messageId,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
  }) async {
    final msg = await getPuzzleMessage(conversationId, messageId);
    final payload = msg?.puzzle;
    if (payload == null) {
      throw StateError('Puzzle message not found');
    }

    final prev = payload.stateFor('me');
    final nextUserState = prev.copyWith(
      status: PuzzleSolveStatus.solved,
      bestTimeSeconds: prev.bestTimeSeconds == null
          ? elapsedSeconds
          : math.min(prev.bestTimeSeconds!, elapsedSeconds),
      hintsUsed: hintsUsed,
      attempts: wrongAttempts,
    );
    final nextPayload = payload.copyWith(
      userStates: {...payload.userStates, 'me': nextUserState},
      solvedBy: payload.isGroup && payload.solvedBy == null
          ? 'You'
          : payload.solvedBy,
      tryingUsers: payload.tryingUsers.where((u) => u != 'You').toList(),
    );
    await _chat.updatePuzzlePayload(conversationId, messageId, nextPayload);

    final score = math.max(
      0,
      1000 - elapsedSeconds * 5 - hintsUsed * 100 - wrongAttempts * 50,
    );

    final stats = await getPuzzleStats();
    final nextSolved = stats.solvedCount + 1;
    final nextStreak = stats.streak + 1;
    final nextBest = stats.bestTimeSeconds == null
        ? elapsedSeconds
        : math.min(stats.bestTimeSeconds!, elapsedSeconds);

    final earned = <String>[
      if (nextSolved >= 1) 'First solve',
      if (elapsedSeconds < 30) 'Speedster <30s',
      if (nextSolved >= 10) 'Brainy x10',
      if (payload.config.difficulty == PuzzleDifficulty.hard ||
          payload.config.difficulty == PuzzleDifficulty.expert)
        'Hard-mode hero',
      if (payload.isGroup) 'Group hero',
    ];
    final newBadges =
        earned.where((b) => !stats.badges.contains(b)).toList();
    final nextStats = PuzzleStats(
      solvedCount: nextSolved,
      bestTimeSeconds: nextBest,
      streak: nextStreak,
      badges: [...stats.badges, ...newBadges],
      xp: stats.xp + (score ~/ 10),
      lastDailyDate: stats.lastDailyDate,
    );
    await _prefs.setString(
      _statsKey,
      jsonEncode(PuzzleModel.statsToJson(nextStats)),
    );

    return SolvePuzzleOutcome(
      payload: nextPayload,
      score: score,
      newBadges: newBadges,
    );
  }

  @override
  Future<SolvePuzzleOutcome> recordPracticeSolve({
    required PuzzleDifficulty difficulty,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
    bool isDaily = false,
  }) async {
    final score = math.max(
      0,
      1000 - elapsedSeconds * 5 - hintsUsed * 100 - wrongAttempts * 50,
    );
    final stats = await getPuzzleStats();
    final nextSolved = stats.solvedCount + 1;
    final nextStreak = stats.streak + 1;
    final nextBest = stats.bestTimeSeconds == null
        ? elapsedSeconds
        : math.min(stats.bestTimeSeconds!, elapsedSeconds);
    final earned = <String>[
      if (nextSolved >= 1) 'First solve',
      if (elapsedSeconds < 30) 'Speedster <30s',
      if (nextSolved >= 10) 'Brainy x10',
      if (difficulty == PuzzleDifficulty.hard ||
          difficulty == PuzzleDifficulty.expert)
        'Hard-mode hero',
    ];
    final newBadges =
        earned.where((b) => !stats.badges.contains(b)).toList();
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final nextStats = PuzzleStats(
      solvedCount: nextSolved,
      bestTimeSeconds: nextBest,
      streak: nextStreak,
      badges: [...stats.badges, ...newBadges],
      xp: stats.xp + (score ~/ 10),
      lastDailyDate: isDaily ? today : stats.lastDailyDate,
    );
    await _prefs.setString(
      _statsKey,
      jsonEncode(PuzzleModel.statsToJson(nextStats)),
    );

    return SolvePuzzleOutcome(
      payload: PuzzlePayload(
        config: PuzzleConfig.defaults(
          type: PuzzleType.word,
          difficulty: difficulty,
        ),
        content: const LockedContent(text: 'Practice solved!'),
      ),
      score: score,
      newBadges: newBadges,
    );
  }

  @override
  Future<PuzzlePayload> failPuzzle({
    required String conversationId,
    required String messageId,
    required int hintsUsed,
    required int wrongAttempts,
  }) async {
    final msg = await getPuzzleMessage(conversationId, messageId);
    final payload = msg?.puzzle;
    if (payload == null) throw StateError('Puzzle message not found');

    final nextUserState = payload.stateFor('me').copyWith(
          status: PuzzleSolveStatus.failed,
          hintsUsed: hintsUsed,
          attempts: wrongAttempts,
        );
    final nextPayload = payload.copyWith(
      userStates: {...payload.userStates, 'me': nextUserState},
    );
    await _chat.updatePuzzlePayload(conversationId, messageId, nextPayload);

    final stats = await getPuzzleStats();
    final nextStats = PuzzleStats(
      solvedCount: stats.solvedCount,
      bestTimeSeconds: stats.bestTimeSeconds,
      streak: 0,
      badges: stats.badges,
    );
    await _prefs.setString(
      _statsKey,
      jsonEncode(PuzzleModel.statsToJson(nextStats)),
    );
    return nextPayload;
  }

  @override
  Future<String?> requestHint(String conversationId, String messageId) async {
    final msg = await getPuzzleMessage(conversationId, messageId);
    final payload = msg?.puzzle;
    if (payload == null) return null;
    final current = payload.stateFor('me');
    if (current.hintsUsed >= payload.config.maxHints) return null;
    final nextPayload = payload.copyWith(
      userStates: {
        ...payload.userStates,
        'me': current.copyWith(hintsUsed: current.hintsUsed + 1),
      },
    );
    await _chat.updatePuzzlePayload(conversationId, messageId, nextPayload);
    return payload.config.hint?.isNotEmpty == true
        ? payload.config.hint
        : 'Look closely at the pattern!';
  }

  @override
  Future<List<PuzzleHistoryItem>> getPuzzleHistory() async {
    final convs = await _chat.getConversations();
    final items = <PuzzleHistoryItem>[];
    for (final c in convs) {
      final msgs = await _chat.getMessages(c.id);
      for (final m in msgs) {
        if (m.type == MessageType.puzzle && m.puzzle != null && !m.isDeleted) {
          items.add(
            PuzzleHistoryItem(
              messageId: m.id,
              conversationId: c.id,
              conversationName: c.name,
              senderName: m.isMe ? 'You' : (m.senderName ?? c.name),
              isMe: m.isMe,
              time: m.time,
              payload: m.puzzle!,
            ),
          );
        }
      }
    }
    items.sort((a, b) => b.time.compareTo(a.time));
    return items;
  }

  @override
  Future<PuzzleStats> getPuzzleStats() async {
    final raw = _prefs.getString(_statsKey);
    if (raw == null) return const PuzzleStats();
    return PuzzleModel.statsFromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }
}
