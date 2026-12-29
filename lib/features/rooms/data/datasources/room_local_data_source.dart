import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:namma_chat/core/error/exceptions.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/rooms/data/models/room_model.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class RoomDataSource {
  Stream<RoomPresence> watchPresence(String roomId);
  Future<List<RoomEntity>> getRooms();
  Future<RoomEntity?> getRoom(String id);
  Future<RoomEntity> createRoom({
    required String name,
    required String description,
    required RoomType type,
    required RoomPrivacy privacy,
    required int themeIndex,
    RoomLighting lighting = RoomLighting.night,
    String lightingMode = 'auto',
    bool ambienceEnabled = true,
    int capacity = 12,
    List<String> tags = const [],
    List<RoomMember> extraMembers = const [],
    bool pinnedWhiteboard = false,
  });
  Future<RoomEntity> updateRoom(RoomEntity room);
  Future<void> deleteRoom(String id);
  Future<RoomEntity> joinRoom(String id, {String? inviteCode});
  Future<RoomEntity> joinByInviteCode(String inviteCode);
  Future<void> leaveRoom(String id);
  Future<void> saveAvatar(AvatarConfig config);
  Future<AvatarConfig?> getAvatar();
  Future<RoomEntity> kickMember(String roomId, String userId);
  Future<RoomEntity> muteMember(String roomId, String userId, bool muted);
  Future<RoomEntity> banMember(String roomId, String userId);
  Future<RoomEntity> setMemberRole(String roomId, String userId, RoomRole role);
  Future<void> reportMember(String roomId, String userId, String reason);

  void moveMyAvatar(String roomId, double x, double y, {String? sittingOnId});
  void setMyExpression(String roomId, AvatarExpression expression);
  void setMySpeaking(String roomId, bool speaking);
  void sendRoomChat(String roomId, String text);
  void sendEmote(String roomId, String emoji);
  void sendHeart(String roomId, String targetUserId, String targetName);
  void setActivePoll(String roomId, PollData? poll);
  void voteRoomPoll(String roomId, String optionId);
  void setGameOn(String roomId, bool gameOn);
}

class RoomLocalDataSourceImpl implements RoomDataSource {
  RoomLocalDataSourceImpl(this._prefs);
  final SharedPreferences _prefs;

  static const _roomsKey = 'rooms_v1';
  static const _avatarKey = 'my_avatar_v1';

  final Map<String, StreamController<RoomPresence>> _controllers = {};
  final Map<String, RoomPresence> _presence = {};
  final Map<String, Timer> _simTimers = {};

  static const _simLines = [
    'Hey everyone!',
    'Love this room vibe ✨',
    'Anyone up for a quick game?',
    'Putting on some chill beats 🎵',
    'Brb grabbing chai ☕',
  ];

  @override
  Stream<RoomPresence> watchPresence(String roomId) {
    final ctrl = _controllers.putIfAbsent(
      roomId,
      () => StreamController<RoomPresence>.broadcast(
        onCancel: () => _simTimers[roomId]?.cancel(),
      ),
    );
    _ensurePresence(roomId);
    _startSim(roomId);
    Future.microtask(() {
      if (!ctrl.isClosed && _presence[roomId] != null) {
        ctrl.add(_presence[roomId]!);
      }
    });
    return ctrl.stream;
  }

  Future<void> _ensurePresence(String roomId) async {
    if (_presence.containsKey(roomId)) return;
    final myAvatar = (await getAvatar()) ?? const AvatarConfig();
    final room = await getRoom(roomId);
    final members = room?.members ?? const [];
    final residents = <RoomResident>[
      RoomResident(
        userId: 'me',
        name: 'You',
        x: 5,
        y: 6,
        avatar: myAvatar,
      ),
      for (int i = 0; i < members.length; i++)
        if (members[i].userId != 'me' && !members[i].banned)
          RoomResident(
            userId: members[i].userId,
            name: members[i].name,
            x: (2 + i * 2).toDouble().clamp(1, 8),
            y: (3 + (i % 2) * 3).toDouble().clamp(1, 8),
            avatar: AvatarConfig(
              skinIndex: (i + 1) % 6,
              hairStyle: (i + 2) % 6,
              hairColorIndex: i % 6,
              outfitStyle: i % 6,
              outfitColorIndex: (i + 2) % 7,
              accessory: AvatarAccessory.values[i % AvatarAccessory.values.length],
            ),
          ),
    ];
    _presence[roomId] = RoomPresence(roomId: roomId, residents: residents);
    _emit(roomId);
  }

  void _emit(String roomId) {
    final p = _presence[roomId];
    final c = _controllers[roomId];
    if (p != null && c != null && !c.isClosed) {
      c.add(p);
    }
  }

  void _startSim(String roomId) {
    if (_simTimers[roomId]?.isActive == true) return;
    final rng = math.Random();
    _simTimers[roomId] = Timer.periodic(const Duration(seconds: 3), (_) {
      final p = _presence[roomId];
      if (p == null || p.residents.length <= 1) return;
      final npcs = p.residents.where((r) => r.userId != 'me').toList();
      if (npcs.isEmpty) return;
      final target = npcs[rng.nextInt(npcs.length)];
      final nx = (target.x + (rng.nextInt(3) - 1)).clamp(1.0, 8.0);
      final ny = (target.y + (rng.nextInt(3) - 1)).clamp(1.0, 8.0);
      final speak = rng.nextInt(4) == 0;
      final emote = !speak && rng.nextInt(5) == 0
          ? const ['👋', '❤️', '😂', '✨', '🎵'][rng.nextInt(5)]
          : null;
      final line = speak ? _simLines[rng.nextInt(_simLines.length)] : null;
      final expr = AvatarExpression
          .values[rng.nextInt(AvatarExpression.values.length)];

      final updatedResidents = p.residents.map((r) {
        if (r.userId != target.userId) return r;
        return r.copyWith(
          x: nx,
          y: ny,
          isSpeaking: speak,
          speechText: line,
          clearSpeech: !speak,
          emote: emote ?? r.emote,
          emoteAt: emote != null ? DateTime.now() : r.emoteAt,
          avatar: r.avatar.copyWith(expression: expr),
        );
      }).toList();

      final nextChat = speak && line != null
          ? [
              ...p.chatLines,
              RoomChatLine(
                id: 'rc_${DateTime.now().microsecondsSinceEpoch}',
                userId: target.userId,
                name: target.name,
                text: line,
                time: DateTime.now(),
              ),
            ]
          : p.chatLines;

      _presence[roomId] = RoomPresence(
        roomId: roomId,
        residents: updatedResidents,
        chatLines: nextChat.length > 40
            ? nextChat.sublist(nextChat.length - 40)
            : nextChat,
        activePoll: p.activePoll,
        gameOn: p.gameOn,
      );
      _emit(roomId);
    });
  }

  Future<List<RoomEntity>> _readRooms() async {
    final raw = _prefs.getString(_roomsKey);
    if (raw == null || raw.isEmpty) {
      final seeded = _seedRooms();
      await _writeRooms(seeded);
      return seeded;
    }
    try {
      final parsed = (jsonDecode(raw) as List)
          .map((e) => RoomModel.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      if (parsed.isEmpty) {
        final seeded = _seedRooms();
        await _writeRooms(seeded);
        return seeded;
      }
      // Ensure old installs with fewer/legacy rooms also see all 8 demo rooms
      final seeded = _seedRooms();
      final existingIds = parsed.map((r) => r.id).toSet();
      final missing = seeded.where((s) => !existingIds.contains(s.id)).toList();
      if (missing.isNotEmpty) {
        final merged = [...parsed, ...missing];
        await _writeRooms(merged);
        return merged;
      }
      return parsed;
    } catch (_) {
      final seeded = _seedRooms();
      await _writeRooms(seeded);
      return seeded;
    }
  }

  Future<void> _writeRooms(List<RoomEntity> rooms) async {
    await _prefs.setString(
      _roomsKey,
      jsonEncode([for (final r in rooms) RoomModel.toJson(r)]),
    );
  }

  @override
  Future<List<RoomEntity>> getRooms() => _readRooms();

  @override
  Future<RoomEntity?> getRoom(String id) async {
    final rooms = await _readRooms();
    return rooms.where((r) => r.id == id).firstOrNull;
  }

  @override
  Future<RoomEntity> createRoom({
    required String name,
    required String description,
    required RoomType type,
    required RoomPrivacy privacy,
    required int themeIndex,
    RoomLighting lighting = RoomLighting.night,
    String lightingMode = 'auto',
    bool ambienceEnabled = true,
    int capacity = 12,
    List<String> tags = const [],
    List<RoomMember> extraMembers = const [],
    bool pinnedWhiteboard = false,
  }) async {
    final rooms = await _readRooms();
    final now = DateTime.now();
    final code = 'NM${(1000 + math.Random().nextInt(8999))}';
    final room = RoomEntity(
      id: 'room_${now.microsecondsSinceEpoch}',
      name: name,
      description: description,
      type: type,
      privacy: privacy,
      themeIndex: themeIndex,
      lighting: lighting,
      lightingMode: lightingMode,
      ambienceEnabled: ambienceEnabled,
      capacity: capacity,
      tags: tags,
      pinnedWhiteboard: pinnedWhiteboard,
      furniture: _defaultFurniture(type),
      members: [
        const RoomMember(userId: 'me', name: 'You', role: RoomRole.owner),
        const RoomMember(userId: 'c2', name: 'Priya'),
        ...extraMembers.where((m) => m.userId != 'me' && m.userId != 'c2'),
      ],
      inviteCode: code,
      createdAt: now,
    );
    await _writeRooms([room, ...rooms]);
    return room;
  }

  @override
  Future<RoomEntity> updateRoom(RoomEntity room) async {
    final rooms = await _readRooms();
    final next = rooms.map((r) => r.id == room.id ? room : r).toList();
    await _writeRooms(next);
    return room;
  }

  @override
  Future<void> deleteRoom(String id) async {
    final rooms = await _readRooms();
    await _writeRooms(rooms.where((r) => r.id != id).toList());
  }

  @override
  Future<RoomEntity> joinRoom(String id, {String? inviteCode}) async {
    final rooms = await _readRooms();
    final room = rooms.where((r) => r.id == id).firstOrNull;
    if (room == null) throw const CacheException('Room not found');
    final me = room.members.where((m) => m.userId == 'me').firstOrNull;
    if (me?.banned == true) {
      throw const CacheException('You were banned from this room');
    }
    if (room.privacy == RoomPrivacy.private &&
        me == null &&
        inviteCode?.trim().toUpperCase() != room.inviteCode.toUpperCase()) {
      throw const CacheException('Invalid invite code');
    }
    if (me != null) return room;
    final updated = room.copyWith(
      members: [
        ...room.members,
        const RoomMember(userId: 'me', name: 'You', role: RoomRole.member),
      ],
    );
    await updateRoom(updated);
    return updated;
  }

  @override
  Future<RoomEntity> joinByInviteCode(String inviteCode) async {
    final code = inviteCode.trim().toUpperCase();
    if (code.isEmpty) throw const CacheException('Enter an invite code');
    final rooms = await _readRooms();
    final match = rooms
        .where((r) => r.inviteCode.toUpperCase() == code)
        .firstOrNull;
    if (match == null) {
      throw const CacheException('No room found for that invite code');
    }
    return joinRoom(match.id, inviteCode: code);
  }

  @override
  Future<void> leaveRoom(String id) async {
    final room = await getRoom(id);
    if (room == null) return;
    await updateRoom(
      room.copyWith(
        members: room.members.where((m) => m.userId != 'me').toList(),
      ),
    );
  }

  @override
  Future<void> saveAvatar(AvatarConfig config) async {
    await _prefs.setString(
      _avatarKey,
      jsonEncode(RoomModel.avatarToJson(config)),
    );
  }

  @override
  Future<AvatarConfig?> getAvatar() async {
    final raw = _prefs.getString(_avatarKey);
    if (raw == null) return null;
    return RoomModel.avatarFromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  @override
  Future<RoomEntity> kickMember(String roomId, String userId) async {
    final room = await getRoom(roomId);
    if (room == null) throw const CacheException('Room not found');
    final next = room.copyWith(
      members: room.members.where((m) => m.userId != userId).toList(),
    );
    await updateRoom(next);
    final p = _presence[roomId];
    if (p != null) {
      _presence[roomId] = RoomPresence(
        roomId: roomId,
        residents: p.residents.where((r) => r.userId != userId).toList(),
        chatLines: p.chatLines,
        activePoll: p.activePoll,
        gameOn: p.gameOn,
      );
      _emit(roomId);
    }
    return next;
  }

  @override
  Future<RoomEntity> muteMember(
    String roomId,
    String userId,
    bool muted,
  ) async {
    final room = await getRoom(roomId);
    if (room == null) throw const CacheException('Room not found');
    return updateRoom(
      room.copyWith(
        members: room.members
            .map((m) => m.userId == userId ? m.copyWith(muted: muted) : m)
            .toList(),
      ),
    );
  }

  @override
  Future<RoomEntity> banMember(String roomId, String userId) async {
    final room = await getRoom(roomId);
    if (room == null) throw const CacheException('Room not found');
    return updateRoom(
      room.copyWith(
        members: room.members
            .map((m) => m.userId == userId ? m.copyWith(banned: true) : m)
            .toList(),
      ),
    );
  }

  @override
  Future<RoomEntity> setMemberRole(
    String roomId,
    String userId,
    RoomRole role,
  ) async {
    final room = await getRoom(roomId);
    if (room == null) throw const CacheException('Room not found');
    return updateRoom(
      room.copyWith(
        members: room.members
            .map((m) => m.userId == userId ? m.copyWith(role: role) : m)
            .toList(),
      ),
    );
  }

  @override
  Future<void> reportMember(
      String roomId, String userId, String reason) async {}

  @override
  void moveMyAvatar(String roomId, double x, double y, {String? sittingOnId}) {
    final p = _presence[roomId];
    if (p == null) return;
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents
          .map((r) => r.userId == 'me'
              ? r.copyWith(
                  x: x,
                  y: y,
                  sittingOnId: sittingOnId,
                  clearSitting: sittingOnId == null,
                )
              : r)
          .toList(),
      chatLines: p.chatLines,
      activePoll: p.activePoll,
      gameOn: p.gameOn,
    );
    _emit(roomId);
  }

  @override
  void setMyExpression(String roomId, AvatarExpression expression) {
    final p = _presence[roomId];
    if (p == null) return;
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents
          .map((r) => r.userId == 'me'
              ? r.copyWith(avatar: r.avatar.copyWith(expression: expression))
              : r)
          .toList(),
      chatLines: p.chatLines,
      activePoll: p.activePoll,
      gameOn: p.gameOn,
    );
    _emit(roomId);
  }

  @override
  void setMySpeaking(String roomId, bool speaking) {
    final p = _presence[roomId];
    if (p == null) return;
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents
          .map((r) => r.userId == 'me' ? r.copyWith(isSpeaking: speaking) : r)
          .toList(),
      chatLines: p.chatLines,
      activePoll: p.activePoll,
      gameOn: p.gameOn,
    );
    _emit(roomId);
  }

  @override
  void sendRoomChat(String roomId, String text) {
    final p = _presence[roomId];
    if (p == null) return;
    final line = RoomChatLine(
      id: 'rc_${DateTime.now().microsecondsSinceEpoch}',
      userId: 'me',
      name: 'You',
      text: text,
      time: DateTime.now(),
    );
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: [...p.residents],
      chatLines: [...p.chatLines, line],
      activePoll: p.activePoll,
      gameOn: p.gameOn,
      heartTargetUserId: p.heartTargetUserId,
      heartTick: p.heartTick,
    );
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents
          .map((r) => r.userId == 'me'
              ? r.copyWith(speechText: text, isSpeaking: true)
              : r)
          .toList(),
      chatLines: [...p.chatLines, line],
      activePoll: p.activePoll,
      gameOn: p.gameOn,
      heartTargetUserId: p.heartTargetUserId,
      heartTick: p.heartTick,
    );
    _emit(roomId);
  }

  @override
  void sendEmote(String roomId, String emoji) {
    final p = _presence[roomId];
    if (p == null) return;
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents
          .map((r) => r.userId == 'me'
              ? r.copyWith(emote: emoji, emoteAt: DateTime.now())
              : r)
          .toList(),
      chatLines: p.chatLines,
      activePoll: p.activePoll,
      gameOn: p.gameOn,
      heartTargetUserId: p.heartTargetUserId,
      heartTick: p.heartTick,
    );
    _emit(roomId);
  }

  @override
  void sendHeart(String roomId, String targetUserId, String targetName) {
    final p = _presence[roomId];
    if (p == null) return;
    final sysLine = RoomChatLine(
      id: 'rc_sys_${DateTime.now().microsecondsSinceEpoch}',
      userId: 'system',
      name: 'System',
      text: 'You sent a heart to $targetName ❤️',
      time: DateTime.now(),
    );
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents,
      chatLines: [...p.chatLines, sysLine],
      activePoll: p.activePoll,
      gameOn: p.gameOn,
      heartTargetUserId: targetUserId,
      heartTick: p.heartTick + 1,
    );
    _emit(roomId);
  }

  @override
  void setActivePoll(String roomId, PollData? poll) {
    final p = _presence[roomId];
    if (p == null) return;
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents,
      chatLines: p.chatLines,
      activePoll: poll,
      gameOn: p.gameOn,
    );
    _emit(roomId);
  }

  @override
  void voteRoomPoll(String roomId, String optionId) {
    final p = _presence[roomId];
    final poll = p?.activePoll;
    if (p == null || poll == null) return;
    final nextVotes = <String, List<String>>{
      for (final e in poll.votes.entries) e.key: List.of(e.value),
    };
    final cur = nextVotes[optionId] ?? <String>[];
    final has = cur.contains('me');
    if (!poll.multipleAnswers) {
      for (final l in nextVotes.values) {
        l.remove('me');
      }
      if (!has) nextVotes[optionId] = [...(nextVotes[optionId] ?? []), 'me'];
    } else {
      has ? cur.remove('me') : cur.add('me');
      nextVotes[optionId] = cur;
    }
    setActivePoll(roomId, poll.copyWith(votes: nextVotes));
  }

  @override
  void setGameOn(String roomId, bool gameOn) {
    final p = _presence[roomId];
    if (p == null) return;
    _presence[roomId] = RoomPresence(
      roomId: roomId,
      residents: p.residents,
      chatLines: p.chatLines,
      activePoll: p.activePoll,
      gameOn: gameOn,
    );
    _emit(roomId);
  }

  static List<FurnitureItem> defaultFurnitureFor(RoomType type) =>
      _defaultFurniture(type);

  static List<FurnitureItem> _defaultFurniture(RoomType type) {
    switch (type) {
      case RoomType.hangout:
        return const [
          FurnitureItem(id: 'f1', type: FurnitureType.rug, x: 4, y: 4),
          FurnitureItem(id: 'f2', type: FurnitureType.sofa, x: 2, y: 2),
          FurnitureItem(id: 'f3', type: FurnitureType.table, x: 4, y: 4),
          FurnitureItem(id: 'f4', type: FurnitureType.plant, x: 1, y: 1),
          FurnitureItem(id: 'f5', type: FurnitureType.lamp, x: 8, y: 1),
          FurnitureItem(id: 'f6', type: FurnitureType.armchair, x: 6, y: 4),
        ];
      case RoomType.study:
        return const [
          FurnitureItem(id: 'f1', type: FurnitureType.rug, x: 4, y: 4),
          FurnitureItem(id: 'f2', type: FurnitureType.desk, x: 2, y: 2),
          FurnitureItem(id: 'f3', type: FurnitureType.chair, x: 2, y: 3),
          FurnitureItem(id: 'f4', type: FurnitureType.bookshelf, x: 6, y: 1),
          FurnitureItem(id: 'f5', type: FurnitureType.lamp, x: 8, y: 1),
          FurnitureItem(id: 'f6', type: FurnitureType.plant, x: 1, y: 7),
        ];
      case RoomType.gaming:
        return const [
          FurnitureItem(id: 'f1', type: FurnitureType.rug, x: 4, y: 4),
          FurnitureItem(id: 'f2', type: FurnitureType.tv, x: 4, y: 1),
          FurnitureItem(id: 'f3', type: FurnitureType.beanBag, x: 3, y: 4),
          FurnitureItem(id: 'f4', type: FurnitureType.beanBag, x: 6, y: 4),
          FurnitureItem(id: 'f5', type: FurnitureType.speaker, x: 2, y: 1),
          FurnitureItem(id: 'f6', type: FurnitureType.lamp, x: 8, y: 1),
        ];
      case RoomType.music:
        return const [
          FurnitureItem(id: 'f1', type: FurnitureType.rug, x: 4, y: 4),
          FurnitureItem(id: 'f2', type: FurnitureType.speaker, x: 2, y: 1),
          FurnitureItem(id: 'f3', type: FurnitureType.speaker, x: 7, y: 1),
          FurnitureItem(id: 'f4', type: FurnitureType.guitarStand, x: 5, y: 2),
          FurnitureItem(id: 'f5', type: FurnitureType.logBench, x: 3, y: 6),
          FurnitureItem(id: 'f6', type: FurnitureType.plant, x: 1, y: 1),
        ];
      case RoomType.movie:
        return const [
          FurnitureItem(id: 'f1', type: FurnitureType.rug, x: 4, y: 4),
          FurnitureItem(id: 'f2', type: FurnitureType.tv, x: 4, y: 1),
          FurnitureItem(id: 'f3', type: FurnitureType.sofa, x: 3, y: 5),
          FurnitureItem(id: 'f4', type: FurnitureType.popcornTable, x: 6, y: 5),
          FurnitureItem(id: 'f5', type: FurnitureType.lamp, x: 1, y: 1),
        ];
      case RoomType.personal:
        return const [
          FurnitureItem(id: 'f1', type: FurnitureType.rug, x: 4, y: 4),
          FurnitureItem(id: 'f2', type: FurnitureType.bed, x: 1, y: 2),
          FurnitureItem(id: 'f3', type: FurnitureType.desk, x: 6, y: 2),
          FurnitureItem(id: 'f4', type: FurnitureType.plant, x: 8, y: 7),
          FurnitureItem(id: 'f5', type: FurnitureType.lamp, x: 8, y: 1),
        ];
    }
  }

  List<RoomEntity> _seedRooms() {
    final now = DateTime.now();
    const demoMembers = [
      RoomMember(userId: 'me', name: 'You', role: RoomRole.owner),
      RoomMember(userId: 'c2', name: 'Priya', role: RoomRole.moderator),
      RoomMember(userId: 'c3', name: 'Arun'),
      RoomMember(userId: 'c4', name: 'Deepa'),
    ];
    const otherMembers = [
      RoomMember(userId: 'c2', name: 'Priya', role: RoomRole.owner),
      RoomMember(userId: 'c3', name: 'Arun'),
      RoomMember(userId: 'c4', name: 'Deepa'),
      RoomMember(userId: 'c5', name: 'Karthik'),
    ];
    return [
      RoomEntity(
        id: 'room_creative',
        name: 'Creative Corner',
        description: 'Share art, sketch ideas, and collaborate with friends.',
        type: RoomType.hangout,
        themeIndex: 0,
        furniture: _defaultFurniture(RoomType.hangout),
        members: demoMembers,
        displayMemberCount: 1240,
        onlineCount: 5,
        inviteCode: 'CREAT1',
        createdAt: now,
      ),
      RoomEntity(
        id: 'room_latenight',
        name: 'Late Night Talks',
        description: 'Cozy conversations, chill stories, and good vibes.',
        type: RoomType.hangout,
        themeIndex: 2,
        lighting: RoomLighting.night,
        furniture: _defaultFurniture(RoomType.hangout),
        members: otherMembers,
        displayMemberCount: 890,
        onlineCount: 7,
        inviteCode: 'NIGHT2',
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      RoomEntity(
        id: 'room_design',
        name: 'Design Studio',
        description: 'UI critiques, moodboards, and creative desk setups.',
        type: RoomType.study,
        themeIndex: 1,
        furniture: _defaultFurniture(RoomType.study),
        members: demoMembers,
        displayMemberCount: 640,
        onlineCount: 4,
        inviteCode: 'DESGN3',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      RoomEntity(
        id: 'room_chill',
        name: 'Chill Room',
        description: 'Grab a seat and hang out anytime.',
        type: RoomType.personal,
        themeIndex: 0,
        furniture: _defaultFurniture(RoomType.personal),
        members: demoMembers,
        displayMemberCount: 420,
        onlineCount: 3,
        inviteCode: 'CHILL4',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      RoomEntity(
        id: 'room_study',
        name: 'Study Hall',
        description: 'Quiet focus session with lo-fi vibes.',
        type: RoomType.study,
        themeIndex: 1,
        lighting: RoomLighting.evening,
        furniture: _defaultFurniture(RoomType.study),
        members: otherMembers,
        displayMemberCount: 1520,
        onlineCount: 9,
        inviteCode: 'STUDY5',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      RoomEntity(
        id: 'room_game',
        name: 'Game Zone',
        description: 'Tic-Tac-Toe & puzzle challenges with friends.',
        type: RoomType.gaming,
        themeIndex: 2,
        lighting: RoomLighting.night,
        furniture: _defaultFurniture(RoomType.gaming),
        members: demoMembers,
        displayMemberCount: 980,
        onlineCount: 6,
        inviteCode: 'GAME06',
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      RoomEntity(
        id: 'room_music',
        name: 'Music Lounge',
        description: 'Share tracks and listen together.',
        type: RoomType.music,
        themeIndex: 3,
        lighting: RoomLighting.evening,
        furniture: _defaultFurniture(RoomType.music),
        members: otherMembers,
        displayMemberCount: 730,
        onlineCount: 5,
        nowPlayingTitle: 'Namma Lo-Fi Beats',
        inviteCode: 'MUSIC7',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      RoomEntity(
        id: 'room_movie',
        name: 'Movie Night',
        description: 'Popcorn ready! Watch party starts soon.',
        type: RoomType.movie,
        themeIndex: 2,
        lighting: RoomLighting.night,
        furniture: _defaultFurniture(RoomType.movie),
        members: demoMembers,
        displayMemberCount: 1100,
        onlineCount: 8,
        nowWatching: 'Vikram (Watch Party)',
        inviteCode: 'MOVIE8',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
