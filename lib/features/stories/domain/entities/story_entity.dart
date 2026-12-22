import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';

enum StoryType { text, image }

class StoryBackgrounds {
  StoryBackgrounds._();

  static const colors = [
    AppColors.ink,
    AppColors.lavenderDark,
    AppColors.tanDark,
    AppColors.lavender,
  ];

  static Color at(int index) => colors[index.clamp(0, colors.length - 1)];

  static Color textColorAt(int index) {
    final i = index.clamp(0, colors.length - 1);
    return i == 3 ? AppColors.ink : AppColors.cream;
  }
}

class StoryEntity extends Equatable {
  const StoryEntity({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.type,
    this.text = '',
    this.backgroundIndex = 0,
    this.imagePath,
    required this.createdAt,
    this.isSeen = false,
  });

  final String id;
  final String authorId;
  final String authorName;
  final StoryType type;
  final String text;
  final int backgroundIndex;
  final String? imagePath;
  final DateTime createdAt;
  final bool isSeen;

  StoryEntity copyWith({bool? isSeen}) => StoryEntity(
        id: id,
        authorId: authorId,
        authorName: authorName,
        type: type,
        text: text,
        backgroundIndex: backgroundIndex,
        imagePath: imagePath,
        createdAt: createdAt,
        isSeen: isSeen ?? this.isSeen,
      );

  @override
  List<Object?> get props => [
        id,
        authorId,
        authorName,
        type,
        text,
        backgroundIndex,
        imagePath,
        createdAt,
        isSeen,
      ];
}
