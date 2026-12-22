import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/stories/data/datasources/stories_local_data_source.dart';
import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';
import 'package:namma_chat/features/stories/domain/repositories/stories_repository.dart';

class StoriesRepositoryImpl implements StoriesRepository {
  StoriesRepositoryImpl(this._dataSource);
  final StoriesDataSource _dataSource;

  @override
  Future<Either<Failure, List<StoryEntity>>> getStories() =>
      guard<List<StoryEntity>>(() => _dataSource.getStories());

  @override
  Future<Either<Failure, StoryEntity>> addTextStory({
    required String authorId,
    required String authorName,
    required String text,
    required int backgroundIndex,
  }) =>
      guard<StoryEntity>(() => _dataSource.addTextStory(
            authorId: authorId,
            authorName: authorName,
            text: text,
            backgroundIndex: backgroundIndex,
          ));

  @override
  Future<Either<Failure, StoryEntity>> addImageStory({
    required String authorId,
    required String authorName,
    required String imagePath,
  }) =>
      guard<StoryEntity>(() => _dataSource.addImageStory(
            authorId: authorId,
            authorName: authorName,
            imagePath: imagePath,
          ));

  @override
  Future<Either<Failure, void>> markSeen(String id) =>
      guard(() => _dataSource.markSeen(id));
}
