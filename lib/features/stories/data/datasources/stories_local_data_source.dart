import 'dart:convert';

import 'package:namma_chat/features/stories/data/models/story_model.dart';
import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class StoriesDataSource {
  Future<List<StoryModel>> getStories();
  Future<StoryModel> addTextStory({
    required String authorId,
    required String authorName,
    required String text,
    required int backgroundIndex,
  });
  Future<StoryModel> addImageStory({
    required String authorId,
    required String authorName,
    required String imagePath,
  });
  Future<void> markSeen(String id);
}

class StoriesLocalDataSourceImpl implements StoriesDataSource {
  StoriesLocalDataSourceImpl(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'stories_v1';

  List<StoryModel> _seed() {
    final now = DateTime.now();
    return [
      StoryModel(
        id: 'st_1',
        authorId: 'c1',
        authorName: 'Amma',
        type: StoryType.text,
        text: 'Filter coffee ready! Come home soon ☕',
        backgroundIndex: 1,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      StoryModel(
        id: 'st_2',
        authorId: 'c2',
        authorName: 'Priya',
        type: StoryType.text,
        text: 'Working on the new Namma Chat UI ✨',
        backgroundIndex: 2,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      StoryModel(
        id: 'st_3',
        authorId: 'c4',
        authorName: 'Divya',
        type: StoryType.text,
        text: 'Weekend hackathon starting tomorrow!',
        backgroundIndex: 0,
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
    ];
  }

  List<StoryModel> _readActive() {
    final raw = _prefs.getString(_key);
    final list = raw == null
        ? _seed()
        : (jsonDecode(raw) as List)
            .map((e) => StoryModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    return list.where((s) => s.createdAt.isAfter(cutoff)).toList();
  }

  Future<void> _save(List<StoryModel> list) async {
    await _prefs.setString(
      _key,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<List<StoryModel>> getStories() async {
    final active = _readActive()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return active;
  }

  @override
  Future<StoryModel> addTextStory({
    required String authorId,
    required String authorName,
    required String text,
    required int backgroundIndex,
  }) async {
    final list = _readActive();
    final item = StoryModel(
      id: 'st_${DateTime.now().millisecondsSinceEpoch}',
      authorId: authorId,
      authorName: authorName,
      type: StoryType.text,
      text: text.trim(),
      backgroundIndex: backgroundIndex,
      createdAt: DateTime.now(),
      isSeen: true,
    );
    await _save([...list, item]);
    return item;
  }

  @override
  Future<StoryModel> addImageStory({
    required String authorId,
    required String authorName,
    required String imagePath,
  }) async {
    final list = _readActive();
    final item = StoryModel(
      id: 'st_${DateTime.now().millisecondsSinceEpoch}',
      authorId: authorId,
      authorName: authorName,
      type: StoryType.image,
      imagePath: imagePath,
      createdAt: DateTime.now(),
      isSeen: true,
    );
    await _save([...list, item]);
    return item;
  }

  @override
  Future<void> markSeen(String id) async {
    final list = _readActive();
    final updated = [
      for (final s in list)
        if (s.id == id)
          StoryModel(
            id: s.id,
            authorId: s.authorId,
            authorName: s.authorName,
            type: s.type,
            text: s.text,
            backgroundIndex: s.backgroundIndex,
            imagePath: s.imagePath,
            createdAt: s.createdAt,
            isSeen: true,
          )
        else
          s,
    ];
    await _save(updated);
  }
}
