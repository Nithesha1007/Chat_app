import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';

class RoomTemplate {
  const RoomTemplate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    required this.themeIndex,
    required this.lighting,
    this.pinnedWhiteboard = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final RoomType type;
  final int themeIndex;
  final RoomLighting lighting;
  final bool pinnedWhiteboard;
}

class RoomTemplates {
  RoomTemplates._();

  static const List<RoomTemplate> all = [
    RoomTemplate(
      id: 'study_together',
      title: 'Study Together',
      subtitle: 'Desks, bookshelf & night lamps',
      type: RoomType.study,
      themeIndex: 0,
      lighting: RoomLighting.night,
    ),
    RoomTemplate(
      id: 'movie_night',
      title: 'Movie Night',
      subtitle: 'Big screen, sofas & popcorn',
      type: RoomType.movie,
      themeIndex: 0,
      lighting: RoomLighting.night,
    ),
    RoomTemplate(
      id: 'game_night',
      title: 'Game Night',
      subtitle: 'Neon arcade, bean bags & TV',
      type: RoomType.gaming,
      themeIndex: 2,
      lighting: RoomLighting.night,
    ),
    RoomTemplate(
      id: 'music_jam',
      title: 'Music Jam',
      subtitle: 'Stage lights, speakers & guitar',
      type: RoomType.music,
      themeIndex: 3,
      lighting: RoomLighting.night,
    ),
    RoomTemplate(
      id: 'birthday_party',
      title: 'Birthday Party',
      subtitle: 'Fairy lights, balloons & treats',
      type: RoomType.hangout,
      themeIndex: 3,
      lighting: RoomLighting.evening,
    ),
    RoomTemplate(
      id: 'trip_planning',
      title: 'Trip Planning',
      subtitle: 'Lounge + pinned whiteboard',
      type: RoomType.hangout,
      themeIndex: 1,
      lighting: RoomLighting.evening,
      pinnedWhiteboard: true,
    ),
  ];
}
