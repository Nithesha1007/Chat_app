import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';
import 'package:namma_chat/features/stories/domain/usecases/stories_usecases.dart';

sealed class StoriesEvent extends Equatable {
  const StoriesEvent();
  @override
  List<Object?> get props => [];
}

class StoriesStarted extends StoriesEvent {
  const StoriesStarted();
}

class StoryTextAdded extends StoriesEvent {
  const StoryTextAdded({
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.backgroundIndex,
  });

  final String authorId;
  final String authorName;
  final String text;
  final int backgroundIndex;

  @override
  List<Object?> get props => [authorId, authorName, text, backgroundIndex];
}

class StoryImageAdded extends StoriesEvent {
  const StoryImageAdded({
    required this.authorId,
    required this.authorName,
    required this.imagePath,
  });

  final String authorId;
  final String authorName;
  final String imagePath;

  @override
  List<Object?> get props => [authorId, authorName, imagePath];
}

class StorySeenMarked extends StoriesEvent {
  const StorySeenMarked(this.id);
  final String id;

  @override
  List<Object?> get props => [id];
}

class AuthorStories extends Equatable {
  const AuthorStories({
    required this.authorId,
    required this.authorName,
    required this.stories,
  });

  final String authorId;
  final String authorName;
  final List<StoryEntity> stories;

  bool get hasUnseen => stories.any((s) => !s.isSeen);

  @override
  List<Object?> get props => [authorId, authorName, stories];
}

class StoriesState extends Equatable {
  const StoriesState({
    this.loading = true,
    this.stories = const [],
    this.errorMessage,
  });

  final bool loading;
  final List<StoryEntity> stories;
  final String? errorMessage;

  List<AuthorStories> get byAuthor {
    final map = <String, List<StoryEntity>>{};
    for (final s in stories) {
      map.putIfAbsent(s.authorId, () => []).add(s);
    }
    final groups = [
      for (final e in map.entries)
        AuthorStories(
          authorId: e.key,
          authorName: e.value.last.authorName,
          stories: e.value,
        ),
    ];
    groups.sort((a, b) {
      if (a.authorId == 'me' && b.authorId != 'me') return -1;
      if (b.authorId == 'me' && a.authorId != 'me') return 1;
      if (a.hasUnseen != b.hasUnseen) return a.hasUnseen ? -1 : 1;
      return b.stories.last.createdAt.compareTo(a.stories.last.createdAt);
    });
    return groups;
  }

  List<StoryEntity> forAuthor(String authorId) =>
      stories.where((s) => s.authorId == authorId).toList();

  @override
  List<Object?> get props => [loading, stories, errorMessage];
}

class StoriesBloc extends Bloc<StoriesEvent, StoriesState> {
  StoriesBloc({
    required GetStories getStories,
    required AddTextStory addTextStory,
    required AddImageStory addImageStory,
    required MarkStorySeen markSeen,
  })  : _getStories = getStories,
        _addTextStory = addTextStory,
        _addImageStory = addImageStory,
        _markSeen = markSeen,
        super(const StoriesState()) {
    on<StoriesStarted>((e, emit) => _load(emit));
    on<StoryTextAdded>(_onTextAdded);
    on<StoryImageAdded>(_onImageAdded);
    on<StorySeenMarked>(_onSeenMarked);
  }

  final GetStories _getStories;
  final AddTextStory _addTextStory;
  final AddImageStory _addImageStory;
  final MarkStorySeen _markSeen;

  Future<void> _load(Emitter<StoriesState> emit) async {
    final res = await _getStories(const NoParams());
    emit(res.fold(
      (f) => StoriesState(loading: false, errorMessage: f.message),
      (list) => StoriesState(loading: false, stories: list),
    ));
  }

  Future<void> _onTextAdded(
    StoryTextAdded e,
    Emitter<StoriesState> emit,
  ) async {
    await _addTextStory(AddTextStoryParams(
      authorId: e.authorId,
      authorName: e.authorName,
      text: e.text,
      backgroundIndex: e.backgroundIndex,
    ));
    await _load(emit);
  }

  Future<void> _onImageAdded(
    StoryImageAdded e,
    Emitter<StoriesState> emit,
  ) async {
    await _addImageStory(AddImageStoryParams(
      authorId: e.authorId,
      authorName: e.authorName,
      imagePath: e.imagePath,
    ));
    await _load(emit);
  }

  Future<void> _onSeenMarked(
    StorySeenMarked e,
    Emitter<StoriesState> emit,
  ) async {
    await _markSeen(IdParams(e.id));
    await _load(emit);
  }
}
