import 'package:namma_chat/features/stories/domain/entities/story_entity.dart';

class StoryModel extends StoryEntity {
  const StoryModel({
    required super.id,
    required super.authorId,
    required super.authorName,
    required super.type,
    super.text,
    super.backgroundIndex,
    super.imagePath,
    required super.createdAt,
    super.isSeen,
  });

  factory StoryModel.fromJson(Map<String, dynamic> json) => StoryModel(
        id: json['id'] as String,
        authorId: json['authorId'] as String,
        authorName: json['authorName'] as String,
        type: StoryType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => StoryType.text,
        ),
        text: (json['text'] as String?) ?? '',
        backgroundIndex: (json['backgroundIndex'] as int?) ?? 0,
        imagePath: json['imagePath'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (json['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ),
        isSeen: (json['isSeen'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'authorId': authorId,
        'authorName': authorName,
        'type': type.name,
        'text': text,
        'backgroundIndex': backgroundIndex,
        'imagePath': imagePath,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'isSeen': isSeen,
      };
}
