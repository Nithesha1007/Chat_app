import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';

class PuzzleModel {
  PuzzleModel._();

  static PuzzlePayload payloadFromJson(Map<String, dynamic> json) {
    final cfgJson = Map<String, dynamic>.from(json['config'] as Map);
    final cntJson = Map<String, dynamic>.from(json['content'] as Map);
    final statesJson =
        Map<String, dynamic>.from((json['userStates'] as Map?) ?? const {});

    return PuzzlePayload(
      config: PuzzleConfig(
        type: PuzzleType.values.firstWhere(
          (t) => t.name == cfgJson['type'],
          orElse: () => PuzzleType.word,
        ),
        difficulty: PuzzleDifficulty.values.firstWhere(
          (d) => d.name == cfgJson['difficulty'],
          orElse: () => PuzzleDifficulty.easy,
        ),
        hint: cfgJson['hint'] as String?,
        answer: cfgJson['answer'] as String?,
        imagePath: cfgJson['imagePath'] as String?,
        gridSize: (cfgJson['gridSize'] as int?) ?? 3,
        pairs: List<String>.from((cfgJson['pairs'] as List?) ?? const []),
        timeLimitSeconds: cfgJson['timeLimitSeconds'] as int?,
        maxHints: (cfgJson['maxHints'] as int?) ?? 2,
        maxAttempts: (cfgJson['maxAttempts'] as int?) ?? 5,
        allowRetry: (cfgJson['allowRetry'] as bool?) ?? true,
      ),
      content: LockedContent(
        text: (cntJson['text'] as String?) ?? '',
        photoPath: cntJson['photoPath'] as String?,
        voicePath: cntJson['voicePath'] as String?,
        voiceDurationMs: cntJson['voiceDurationMs'] as int?,
      ),
      occasion: PuzzleOccasion.values.firstWhere(
        (o) => o.name == json['occasion'],
        orElse: () => PuzzleOccasion.none,
      ),
      isGroup: (json['isGroup'] as bool?) ?? false,
      userStates: {
        for (final entry in statesJson.entries)
          entry.key: _userStateFromJson(
            Map<String, dynamic>.from(entry.value as Map),
          ),
      },
      solvedBy: json['solvedBy'] as String?,
      tryingUsers:
          List<String>.from((json['tryingUsers'] as List?) ?? const []),
    );
  }

  static Map<String, dynamic> payloadToJson(PuzzlePayload p) => {
        'config': {
          'type': p.config.type.name,
          'difficulty': p.config.difficulty.name,
          if (p.config.hint != null) 'hint': p.config.hint,
          if (p.config.answer != null) 'answer': p.config.answer,
          if (p.config.imagePath != null) 'imagePath': p.config.imagePath,
          'gridSize': p.config.gridSize,
          'pairs': p.config.pairs,
          if (p.config.timeLimitSeconds != null)
            'timeLimitSeconds': p.config.timeLimitSeconds,
          'maxHints': p.config.maxHints,
          'maxAttempts': p.config.maxAttempts,
          'allowRetry': p.config.allowRetry,
        },
        'content': {
          'text': p.content.text,
          if (p.content.photoPath != null) 'photoPath': p.content.photoPath,
          if (p.content.voicePath != null) 'voicePath': p.content.voicePath,
          if (p.content.voiceDurationMs != null)
            'voiceDurationMs': p.content.voiceDurationMs,
        },
        'occasion': p.occasion.name,
        'isGroup': p.isGroup,
        'userStates': {
          for (final e in p.userStates.entries)
            e.key: {
              'status': e.value.status.name,
              if (e.value.bestTimeSeconds != null)
                'bestTimeSeconds': e.value.bestTimeSeconds,
              'hintsUsed': e.value.hintsUsed,
              'attempts': e.value.attempts,
            }
        },
        if (p.solvedBy != null) 'solvedBy': p.solvedBy,
        if (p.tryingUsers.isNotEmpty) 'tryingUsers': p.tryingUsers,
      };

  static PuzzleUserState _userStateFromJson(Map<String, dynamic> json) =>
      PuzzleUserState(
        status: PuzzleSolveStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => PuzzleSolveStatus.locked,
        ),
        bestTimeSeconds: json['bestTimeSeconds'] as int?,
        hintsUsed: (json['hintsUsed'] as int?) ?? 0,
        attempts: (json['attempts'] as int?) ?? 0,
      );

  static PuzzleStats statsFromJson(Map<String, dynamic> json) => PuzzleStats(
        solvedCount: (json['solvedCount'] as int?) ?? 0,
        bestTimeSeconds: json['bestTimeSeconds'] as int?,
        streak: (json['streak'] as int?) ?? 0,
        badges: List<String>.from((json['badges'] as List?) ?? const []),
        xp: (json['xp'] as int?) ?? 0,
        lastDailyDate: json['lastDailyDate'] as String?,
      );

  static Map<String, dynamic> statsToJson(PuzzleStats s) => {
        'solvedCount': s.solvedCount,
        if (s.bestTimeSeconds != null) 'bestTimeSeconds': s.bestTimeSeconds,
        'streak': s.streak,
        'badges': s.badges,
        'xp': s.xp,
        if (s.lastDailyDate != null) 'lastDailyDate': s.lastDailyDate,
      };
}
