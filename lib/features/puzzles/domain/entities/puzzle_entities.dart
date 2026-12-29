import 'package:equatable/equatable.dart';

enum PuzzleType { word, emoji, number, memory, jigsaw }

enum PuzzleDifficulty { easy, medium, hard, expert }

enum PuzzleOccasion { none, birthday, anniversary, invite, treasure }

enum PuzzleSolveStatus { locked, solved, failed }

class PuzzleConfig extends Equatable {
  const PuzzleConfig({
    required this.type,
    required this.difficulty,
    this.hint,
    this.answer,
    this.imagePath,
    required this.gridSize,
    this.pairs = const [],
    this.timeLimitSeconds,
    required this.maxHints,
    required this.maxAttempts,
    this.allowRetry = true,
  });

  final PuzzleType type;
  final PuzzleDifficulty difficulty;
  final String? hint;
  final String? answer;
  final String? imagePath;
  final int gridSize;
  final List<String> pairs;
  final int? timeLimitSeconds;
  final int maxHints;
  final int maxAttempts;
  final bool allowRetry;

  factory PuzzleConfig.defaults({
    required PuzzleType type,
    required PuzzleDifficulty difficulty,
    String? hint,
    String? answer,
    String? imagePath,
    List<String> pairs = const [],
    bool? useTimer,
    bool allowRetry = true,
  }) {
    final (int? time, int hints, int grid, int cardCount, int attempts) =
        switch (difficulty) {
      PuzzleDifficulty.easy => (null, 3, 3, 6, 5),
      PuzzleDifficulty.medium => (120, 2, 4, 8, 4),
      PuzzleDifficulty.hard => (90, 1, 5, 12, 3),
      PuzzleDifficulty.expert => (60, 0, 6, 16, 2),
    };
    const defaultEmojis = ['🌟', '🎈', '🎧', '🍀', '🔥', '💎', '🦋', '🍕'];
    final pairCount = cardCount ~/ 2;
    final resolvedPairs = pairs.isNotEmpty
        ? pairs
        : defaultEmojis.take(pairCount).toList();

    return PuzzleConfig(
      type: type,
      difficulty: difficulty,
      hint: hint,
      answer: answer,
      imagePath: imagePath,
      gridSize: grid,
      pairs: resolvedPairs,
      timeLimitSeconds: useTimer == false ? null : time,
      maxHints: hints,
      maxAttempts: attempts,
      allowRetry: allowRetry,
    );
  }

  @override
  List<Object?> get props => [
        type,
        difficulty,
        hint,
        answer,
        imagePath,
        gridSize,
        pairs,
        timeLimitSeconds,
        maxHints,
        maxAttempts,
        allowRetry,
      ];
}

class LockedContent extends Equatable {
  const LockedContent({
    required this.text,
    this.photoPath,
    this.voicePath,
    this.voiceDurationMs,
  });

  final String text;
  final String? photoPath;
  final String? voicePath;
  final int? voiceDurationMs;

  @override
  List<Object?> get props => [text, photoPath, voicePath, voiceDurationMs];
}

class PuzzleUserState extends Equatable {
  const PuzzleUserState({
    this.status = PuzzleSolveStatus.locked,
    this.bestTimeSeconds,
    this.hintsUsed = 0,
    this.attempts = 0,
  });

  final PuzzleSolveStatus status;
  final int? bestTimeSeconds;
  final int hintsUsed;
  final int attempts;

  PuzzleUserState copyWith({
    PuzzleSolveStatus? status,
    int? bestTimeSeconds,
    int? hintsUsed,
    int? attempts,
  }) =>
      PuzzleUserState(
        status: status ?? this.status,
        bestTimeSeconds: bestTimeSeconds ?? this.bestTimeSeconds,
        hintsUsed: hintsUsed ?? this.hintsUsed,
        attempts: attempts ?? this.attempts,
      );

  @override
  List<Object?> get props => [status, bestTimeSeconds, hintsUsed, attempts];
}

/// For now the lock is a UI gate (content is never rendered while locked);
/// with Firebase, verification and content release move to the server.
class PuzzlePayload extends Equatable {
  const PuzzlePayload({
    required this.config,
    required this.content,
    this.occasion = PuzzleOccasion.none,
    this.isGroup = false,
    this.userStates = const {},
    this.solvedBy,
    this.tryingUsers = const [],
  });

  final PuzzleConfig config;
  final LockedContent content;
  final PuzzleOccasion occasion;
  final bool isGroup;
  final Map<String, PuzzleUserState> userStates;
  final String? solvedBy;
  final List<String> tryingUsers;

  PuzzleUserState stateFor(String userKey) =>
      userStates[userKey] ?? const PuzzleUserState();

  PuzzlePayload copyWith({
    Map<String, PuzzleUserState>? userStates,
    String? solvedBy,
    List<String>? tryingUsers,
  }) =>
      PuzzlePayload(
        config: config,
        content: content,
        occasion: occasion,
        isGroup: isGroup,
        userStates: userStates ?? this.userStates,
        solvedBy: solvedBy ?? this.solvedBy,
        tryingUsers: tryingUsers ?? this.tryingUsers,
      );

  @override
  List<Object?> get props => [
        config,
        content,
        occasion,
        isGroup,
        userStates,
        solvedBy,
        tryingUsers,
      ];
}

class PuzzleStats extends Equatable {
  const PuzzleStats({
    this.solvedCount = 0,
    this.bestTimeSeconds,
    this.streak = 0,
    this.badges = const [],
    this.xp = 0,
    this.lastDailyDate,
  });

  final int solvedCount;
  final int? bestTimeSeconds;
  final int streak;
  final List<String> badges;
  final int xp;
  final String? lastDailyDate;

  int get level => (xp ~/ 200) + 1;
  int get levelXp => xp % 200;

  bool get doneDailyToday {
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return lastDailyDate == today;
  }

  @override
  List<Object?> get props => [
        solvedCount,
        bestTimeSeconds,
        streak,
        badges,
        xp,
        lastDailyDate,
      ];
}

class PuzzleHistoryItem extends Equatable {
  const PuzzleHistoryItem({
    required this.messageId,
    required this.conversationId,
    required this.conversationName,
    required this.senderName,
    required this.isMe,
    required this.time,
    required this.payload,
  });

  final String messageId;
  final String conversationId;
  final String conversationName;
  final String senderName;
  final bool isMe;
  final DateTime time;
  final PuzzlePayload payload;

  @override
  List<Object?> get props => [
        messageId,
        conversationId,
        conversationName,
        senderName,
        isMe,
        time,
        payload,
      ];
}
