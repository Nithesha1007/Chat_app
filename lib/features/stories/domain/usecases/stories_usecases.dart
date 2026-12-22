import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';
import 'package:namma_chat/features/stories/domain/repositories/stories_repository.dart';

class GetStories implements UseCase<List<StoryEntity>, NoParams> {
  GetStories(this._repo);
  final StoriesRepository _repo;
  @override
  Future<Either<Failure, List<StoryEntity>>> call(NoParams p) =>
      _repo.getStories();
}

class AddTextStoryParams extends Equatable {
  const AddTextStoryParams({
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

class AddTextStory implements UseCase<StoryEntity, AddTextStoryParams> {
  AddTextStory(this._repo);
  final StoriesRepository _repo;
  @override
  Future<Either<Failure, StoryEntity>> call(AddTextStoryParams p) =>
      _repo.addTextStory(
        authorId: p.authorId,
        authorName: p.authorName,
        text: p.text,
        backgroundIndex: p.backgroundIndex,
      );
}

class AddImageStoryParams extends Equatable {
  const AddImageStoryParams({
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

class AddImageStory implements UseCase<StoryEntity, AddImageStoryParams> {
  AddImageStory(this._repo);
  final StoriesRepository _repo;
  @override
  Future<Either<Failure, StoryEntity>> call(AddImageStoryParams p) =>
      _repo.addImageStory(
        authorId: p.authorId,
        authorName: p.authorName,
        imagePath: p.imagePath,
      );
}

class MarkStorySeen implements UseCase<void, IdParams> {
  MarkStorySeen(this._repo);
  final StoriesRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.markSeen(p.id);
}
