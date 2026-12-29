import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

enum RoomType { personal, hangout, study, gaming, music, movie }

enum RoomPrivacy { public, private, inviteOnly }

enum RoomLighting { day, evening, night }

enum RoomRole { owner, moderator, member }

enum AvatarAccessory { none, glasses, hat, headphones, bow }

enum AvatarExpression { happy, laugh, wow, sleepy, cool }

enum FurnitureType {
  sofa,
  armchair,
  beanBag,
  logBench,
  chair,
  table,
  plant,
  bookshelf,
  tv,
  speaker,
  bed,
  desk,
  lamp,
  rug,
  guitarStand,
  popcornTable,
  poster,
}

class FurnitureSpec {
  const FurnitureSpec({
    required this.w,
    required this.d,
    required this.label,
    this.isSeat = false,
    this.isFlat = false,
  });

  final int w;
  final int d;
  final String label;
  final bool isSeat;
  final bool isFlat;

  static FurnitureSpec of(FurnitureType type) => switch (type) {
        FurnitureType.sofa => const FurnitureSpec(w: 2, d: 1, label: 'Sofa', isSeat: true),
        FurnitureType.armchair => const FurnitureSpec(w: 1, d: 1, label: 'Armchair', isSeat: true),
        FurnitureType.beanBag => const FurnitureSpec(w: 1, d: 1, label: 'Bean bag', isSeat: true),
        FurnitureType.logBench => const FurnitureSpec(w: 2, d: 1, label: 'Log bench', isSeat: true),
        FurnitureType.chair => const FurnitureSpec(w: 1, d: 1, label: 'Chair', isSeat: true),
        FurnitureType.table => const FurnitureSpec(w: 1, d: 1, label: 'Round table'),
        FurnitureType.desk => const FurnitureSpec(w: 2, d: 1, label: 'Desk'),
        FurnitureType.bookshelf => const FurnitureSpec(w: 1, d: 1, label: 'Bookshelf'),
        FurnitureType.bed => const FurnitureSpec(w: 2, d: 2, label: 'Bed', isSeat: true),
        FurnitureType.tv => const FurnitureSpec(w: 2, d: 1, label: 'TV stand'),
        FurnitureType.speaker => const FurnitureSpec(w: 1, d: 1, label: 'Speaker'),
        FurnitureType.lamp => const FurnitureSpec(w: 1, d: 1, label: 'Floor lamp'),
        FurnitureType.plant => const FurnitureSpec(w: 1, d: 1, label: 'Plant'),
        FurnitureType.rug => const FurnitureSpec(w: 2, d: 2, label: 'Rug', isFlat: true),
        FurnitureType.guitarStand => const FurnitureSpec(w: 1, d: 1, label: 'Guitar stand'),
        FurnitureType.popcornTable => const FurnitureSpec(w: 1, d: 1, label: 'Popcorn table'),
        FurnitureType.poster => const FurnitureSpec(w: 1, d: 1, label: 'Poster', isFlat: true),
      };
}

class FurnitureItem extends Equatable {
  const FurnitureItem({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.rotation = 0,
  });

  final String id;
  final FurnitureType type;
  final int x;
  final int y;
  final int rotation; // 0, 90, 180, 270

  FurnitureItem copyWith({int? x, int? y, int? rotation}) => FurnitureItem(
        id: id,
        type: type,
        x: x ?? this.x,
        y: y ?? this.y,
        rotation: rotation ?? this.rotation,
      );

  @override
  List<Object?> get props => [id, type, x, y, rotation];
}

class RoomMember extends Equatable {
  const RoomMember({
    required this.userId,
    required this.name,
    this.role = RoomRole.member,
    this.muted = false,
    this.banned = false,
  });

  final String userId;
  final String name;
  final RoomRole role;
  final bool muted;
  final bool banned;

  RoomMember copyWith({RoomRole? role, bool? muted, bool? banned}) =>
      RoomMember(
        userId: userId,
        name: name,
        role: role ?? this.role,
        muted: muted ?? this.muted,
        banned: banned ?? this.banned,
      );

  @override
  List<Object?> get props => [userId, name, role, muted, banned];
}

class AvatarConfig extends Equatable {
  const AvatarConfig({
    this.skinIndex = 2,
    this.hairStyle = 1,
    this.hairColorIndex = 0,
    this.outfitStyle = 0,
    this.outfitColorIndex = 1,
    this.accessory = AvatarAccessory.none,
    this.expression = AvatarExpression.happy,
  });

  final int skinIndex;
  final int hairStyle;
  final int hairColorIndex;
  final int outfitStyle;
  final int outfitColorIndex;
  final AvatarAccessory accessory;
  final AvatarExpression expression;

  AvatarConfig copyWith({
    int? skinIndex,
    int? hairStyle,
    int? hairColorIndex,
    int? outfitStyle,
    int? outfitColorIndex,
    AvatarAccessory? accessory,
    AvatarExpression? expression,
  }) =>
      AvatarConfig(
        skinIndex: skinIndex ?? this.skinIndex,
        hairStyle: hairStyle ?? this.hairStyle,
        hairColorIndex: hairColorIndex ?? this.hairColorIndex,
        outfitStyle: outfitStyle ?? this.outfitStyle,
        outfitColorIndex: outfitColorIndex ?? this.outfitColorIndex,
        accessory: accessory ?? this.accessory,
        expression: expression ?? this.expression,
      );

  @override
  List<Object?> get props => [
        skinIndex,
        hairStyle,
        hairColorIndex,
        outfitStyle,
        outfitColorIndex,
        accessory,
        expression,
      ];
}

class RoomEntity extends Equatable {
  const RoomEntity({
    required this.id,
    required this.name,
    this.description = '',
    required this.type,
    this.privacy = RoomPrivacy.public,
    this.themeIndex = 0,
    this.lighting = RoomLighting.day,
    this.gridRows = 10,
    this.gridCols = 10,
    this.furniture = const [],
    this.wallDecor = 'stars',
    this.members = const [],
    this.displayMemberCount,
    this.onlineCount,
    this.nowWatching,
    this.nowPlayingTitle,
    this.nowPlayingPath,
    this.photos = const [],
    this.capacity = 12,
    this.tags = const [],
    this.ambienceEnabled = true,
    this.lightingMode = 'auto',
    this.pinnedWhiteboard = false,
    required this.inviteCode,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final RoomType type;
  final RoomPrivacy privacy;
  final int themeIndex;
  final RoomLighting lighting;
  final int gridRows;
  final int gridCols;
  final List<FurnitureItem> furniture;
  final String wallDecor;
  final List<RoomMember> members;
  final int? displayMemberCount;
  final int? onlineCount;
  final String? nowWatching;
  final String? nowPlayingTitle;
  final String? nowPlayingPath;
  final List<String> photos;
  final int capacity;
  final List<String> tags;
  final bool ambienceEnabled;
  final String lightingMode;
  final bool pinnedWhiteboard;
  final String inviteCode;
  final DateTime createdAt;

  int get effectiveMemberCount =>
      displayMemberCount ?? members.where((m) => !m.banned).length;

  int get effectiveOnlineCount =>
      onlineCount ?? members.where((m) => !m.banned).length;

  RoomRole roleOf(String userId) =>
      members.where((m) => m.userId == userId).firstOrNull?.role ??
      RoomRole.member;

  bool canManage(String userId) {
    final r = roleOf(userId);
    return r == RoomRole.owner || r == RoomRole.moderator;
  }

  RoomEntity copyWith({
    String? name,
    String? description,
    RoomType? type,
    RoomPrivacy? privacy,
    int? themeIndex,
    RoomLighting? lighting,
    List<FurnitureItem>? furniture,
    String? wallDecor,
    List<RoomMember>? members,
    String? nowWatching,
    bool clearWatching = false,
    String? nowPlayingTitle,
    String? nowPlayingPath,
    List<String>? photos,
    int? capacity,
    List<String>? tags,
    bool? ambienceEnabled,
    String? lightingMode,
    bool? pinnedWhiteboard,
  }) =>
      RoomEntity(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        type: type ?? this.type,
        privacy: privacy ?? this.privacy,
        themeIndex: themeIndex ?? this.themeIndex,
        lighting: lighting ?? this.lighting,
        gridRows: gridRows,
        gridCols: gridCols,
        furniture: furniture ?? this.furniture,
        wallDecor: wallDecor ?? this.wallDecor,
        members: members ?? this.members,
        displayMemberCount: displayMemberCount,
        onlineCount: onlineCount,
        nowWatching: clearWatching ? null : (nowWatching ?? this.nowWatching),
        nowPlayingTitle: nowPlayingTitle ?? this.nowPlayingTitle,
        nowPlayingPath: nowPlayingPath ?? this.nowPlayingPath,
        photos: photos ?? this.photos,
        capacity: capacity ?? this.capacity,
        tags: tags ?? this.tags,
        ambienceEnabled: ambienceEnabled ?? this.ambienceEnabled,
        lightingMode: lightingMode ?? this.lightingMode,
        pinnedWhiteboard: pinnedWhiteboard ?? this.pinnedWhiteboard,
        inviteCode: inviteCode,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        type,
        privacy,
        themeIndex,
        lighting,
        gridRows,
        gridCols,
        furniture,
        wallDecor,
        members,
        displayMemberCount,
        onlineCount,
        nowWatching,
        nowPlayingTitle,
        nowPlayingPath,
        photos,
        capacity,
        tags,
        ambienceEnabled,
        lightingMode,
        pinnedWhiteboard,
        inviteCode,
        createdAt,
      ];
}

class RoomResident extends Equatable {
  const RoomResident({
    required this.userId,
    required this.name,
    required this.x,
    required this.y,
    required this.avatar,
    this.isSpeaking = false,
    this.speechText,
    this.sittingOnId,
    this.emote,
    this.emoteAt,
  });

  final String userId;
  final String name;
  final double x;
  final double y;
  final AvatarConfig avatar;
  final bool isSpeaking;
  final String? speechText;
  final String? sittingOnId;
  final String? emote;
  final DateTime? emoteAt;

  RoomResident copyWith({
    double? x,
    double? y,
    AvatarConfig? avatar,
    bool? isSpeaking,
    String? speechText,
    bool clearSpeech = false,
    String? sittingOnId,
    bool clearSitting = false,
    String? emote,
    DateTime? emoteAt,
    bool clearEmote = false,
  }) =>
      RoomResident(
        userId: userId,
        name: name,
        x: x ?? this.x,
        y: y ?? this.y,
        avatar: avatar ?? this.avatar,
        isSpeaking: isSpeaking ?? this.isSpeaking,
        speechText: clearSpeech ? null : (speechText ?? this.speechText),
        sittingOnId: clearSitting ? null : (sittingOnId ?? this.sittingOnId),
        emote: clearEmote ? null : (emote ?? this.emote),
        emoteAt: clearEmote ? null : (emoteAt ?? this.emoteAt),
      );

  @override
  List<Object?> get props => [
        userId,
        name,
        x,
        y,
        avatar,
        isSpeaking,
        speechText,
        sittingOnId,
        emote,
        emoteAt,
      ];
}

class RoomChatLine extends Equatable {
  const RoomChatLine({
    required this.id,
    required this.userId,
    required this.name,
    required this.text,
    required this.time,
  });

  final String id;
  final String userId;
  final String name;
  final String text;
  final DateTime time;

  @override
  List<Object?> get props => [id, userId, name, text, time];
}

class RoomPresence extends Equatable {
  const RoomPresence({
    required this.roomId,
    this.residents = const [],
    this.chatLines = const [],
    this.recentJoinName,
    this.activePoll,
    this.gameOn = false,
    this.heartTargetUserId,
    this.heartTick = 0,
  });

  final String roomId;
  final List<RoomResident> residents;
  final List<RoomChatLine> chatLines;
  final String? recentJoinName;
  final PollData? activePoll;
  final bool gameOn;
  final String? heartTargetUserId;
  final int heartTick;

  @override
  List<Object?> get props => [
        roomId,
        residents,
        chatLines,
        recentJoinName,
        activePoll,
        gameOn,
        heartTargetUserId,
        heartTick,
      ];
}
