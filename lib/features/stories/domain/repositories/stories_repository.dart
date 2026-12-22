import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';

abstract class StoriesRepository {
  Future<Either<Failure, List<StoryEntity>>> getStories();

  Future<Either<Failure, StoryEntity>> addTextStory({
    required String authorId,
    required String authorName,
    required String text,
    required int backgroundIndex,
  });

  Future<Either<Failure, StoryEntity>> addImageStory({
    required String authorId,
    required String authorName,
    required String imagePath,
  });

  Future<Either<Failure, void>> markSeen(String id);
}
