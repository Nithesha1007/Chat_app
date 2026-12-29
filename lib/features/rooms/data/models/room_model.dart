import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';

class RoomModel {
  RoomModel._();

  static RoomEntity fromJson(Map<String, dynamic> json) => RoomEntity(
        id: json['id'] as String,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        type: RoomType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => RoomType.hangout,
        ),
        privacy: RoomPrivacy.values.firstWhere(
          (p) => p.name == json['privacy'],
          orElse: () => RoomPrivacy.public,
        ),
        themeIndex: (json['themeIndex'] as int?) ?? 0,
        lighting: RoomLighting.values.firstWhere(
          (l) => l.name == json['lighting'],
          orElse: () => RoomLighting.day,
        ),
        gridRows: (json['gridRows'] as int?) ?? 10,
        gridCols: (json['gridCols'] as int?) ?? 10,
        furniture: ((json['furniture'] as List?) ?? const [])
            .map((e) => _furnitureFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        wallDecor: (json['wallDecor'] as String?) ?? 'stars',
        members: ((json['members'] as List?) ?? const [])
            .map((e) => _memberFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        displayMemberCount: json['displayMemberCount'] as int?,
        onlineCount: json['onlineCount'] as int?,
        nowWatching: json['nowWatching'] as String?,
        nowPlayingTitle: json['nowPlayingTitle'] as String?,
        nowPlayingPath: json['nowPlayingPath'] as String?,
        photos: List<String>.from((json['photos'] as List?) ?? const []),
        capacity: (json['capacity'] as int?) ?? 12,
        tags: List<String>.from((json['tags'] as List?) ?? const []),
        ambienceEnabled: (json['ambienceEnabled'] as bool?) ?? true,
        lightingMode: (json['lightingMode'] as String?) ?? 'auto',
        pinnedWhiteboard: (json['pinnedWhiteboard'] as bool?) ?? false,
        inviteCode: (json['inviteCode'] as String?) ?? 'NAMMA',
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      );

  static Map<String, dynamic> toJson(RoomEntity r) => {
        'id': r.id,
        'name': r.name,
        'description': r.description,
        'type': r.type.name,
        'privacy': r.privacy.name,
        'themeIndex': r.themeIndex,
        'lighting': r.lighting.name,
        'gridRows': r.gridRows,
        'gridCols': r.gridCols,
        'furniture': [for (final f in r.furniture) _furnitureToJson(f)],
        'wallDecor': r.wallDecor,
        'members': [for (final m in r.members) _memberToJson(m)],
        if (r.displayMemberCount != null)
          'displayMemberCount': r.displayMemberCount,
        if (r.onlineCount != null) 'onlineCount': r.onlineCount,
        if (r.nowWatching != null) 'nowWatching': r.nowWatching,
        if (r.nowPlayingTitle != null) 'nowPlayingTitle': r.nowPlayingTitle,
        if (r.nowPlayingPath != null) 'nowPlayingPath': r.nowPlayingPath,
        if (r.photos.isNotEmpty) 'photos': r.photos,
        'capacity': r.capacity,
        if (r.tags.isNotEmpty) 'tags': r.tags,
        'ambienceEnabled': r.ambienceEnabled,
        'lightingMode': r.lightingMode,
        if (r.pinnedWhiteboard) 'pinnedWhiteboard': r.pinnedWhiteboard,
        'inviteCode': r.inviteCode,
        'createdAt': r.createdAt.toUtc().toIso8601String(),
      };

  static FurnitureItem _furnitureFromJson(Map<String, dynamic> json) =>
      FurnitureItem(
        id: json['id'] as String,
        type: FurnitureType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => FurnitureType.chair,
        ),
        x: json['x'] as int,
        y: json['y'] as int,
        rotation: (json['rotation'] as int?) ?? 0,
      );

  static Map<String, dynamic> _furnitureToJson(FurnitureItem f) => {
        'id': f.id,
        'type': f.type.name,
        'x': f.x,
        'y': f.y,
        'rotation': f.rotation,
      };

  static RoomMember _memberFromJson(Map<String, dynamic> json) => RoomMember(
        userId: json['userId'] as String,
        name: json['name'] as String,
        role: RoomRole.values.firstWhere(
          (r) => r.name == json['role'],
          orElse: () => RoomRole.member,
        ),
        muted: (json['muted'] as bool?) ?? false,
        banned: (json['banned'] as bool?) ?? false,
      );

  static Map<String, dynamic> _memberToJson(RoomMember m) => {
        'userId': m.userId,
        'name': m.name,
        'role': m.role.name,
        'muted': m.muted,
        'banned': m.banned,
      };

  static AvatarConfig avatarFromJson(Map<String, dynamic> json) => AvatarConfig(
        skinIndex: (json['skinIndex'] as int?) ?? 2,
        hairStyle: (json['hairStyle'] as int?) ?? 1,
        hairColorIndex: (json['hairColorIndex'] as int?) ?? 0,
        outfitStyle: (json['outfitStyle'] as int?) ?? 0,
        outfitColorIndex: (json['outfitColorIndex'] as int?) ?? 1,
        accessory: AvatarAccessory.values.firstWhere(
          (a) => a.name == json['accessory'],
          orElse: () => AvatarAccessory.none,
        ),
        expression: AvatarExpression.values.firstWhere(
          (e) => e.name == json['expression'],
          orElse: () => AvatarExpression.happy,
        ),
      );

  static Map<String, dynamic> avatarToJson(AvatarConfig a) => {
        'skinIndex': a.skinIndex,
        'hairStyle': a.hairStyle,
        'hairColorIndex': a.hairColorIndex,
        'outfitStyle': a.outfitStyle,
        'outfitColorIndex': a.outfitColorIndex,
        'accessory': a.accessory.name,
        'expression': a.expression.name,
      };
}
