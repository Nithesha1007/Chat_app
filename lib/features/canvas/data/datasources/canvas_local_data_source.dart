import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:namma_chat/core/error/exceptions.dart';
import 'package:namma_chat/core/theme/canvas_colors.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';
import 'package:namma_chat/features/canvas/data/models/canvas_model.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_templates.dart';
import 'package:namma_chat/features/chat/data/models/message_model.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class CanvasDataSource {
  Stream<CanvasBoard> watch(String id);
  Future<List<CanvasModel>> getBoards();
  Future<CanvasModel> getBoard(String id);
  Future<CanvasModel> createBoard({
    required String title,
    required String templateId,
    required List<CanvasMember> members,
  });
  Future<CanvasModel> saveBoard(CanvasBoard board);
  Future<void> deleteBoard(String id);
  Future<CanvasModel> duplicateBoard(String id);
  Future<void> renameBoard(String id, String title);

  Future<List<CanvasVersion>> getVersions(String boardId);
  Future<CanvasVersion> saveVersion(CanvasBoard board);
  Future<CanvasModel> restoreVersion(String boardId, String versionId);

  Future<void> addMember(String boardId, CanvasMember member);
  Future<void> removeMember(String boardId, String memberId);
  Future<void> updateMemberRole(
    String boardId,
    String memberId,
    CanvasRole role,
  );

  Future<List<MessageModel>> getCanvasChat(String boardId);
  Future<MessageModel> sendCanvasChat(String boardId, MessageEntity message);
}

class CanvasLocalDataSourceImpl implements CanvasDataSource {
  CanvasLocalDataSourceImpl(this._prefs);

  final SharedPreferences _prefs;
  static const _indexKey = 'canvas_index_v1';
  static String _versionsKey(String id) => 'canvas_versions_v1_$id';
  static String _chatKey(String id) => 'canvas_chat_v1_$id';
  static String _webBoardKey(String id) => 'canvas_board_v1_$id';

  final Map<String, StreamController<CanvasBoard>> _watchers = {};

  StreamController<CanvasBoard> _controllerFor(String id) =>
      _watchers.putIfAbsent(id, () => StreamController<CanvasBoard>.broadcast());

  void _emit(CanvasBoard board) {
    final c = _watchers[board.id];
    if (c != null && !c.isClosed) c.add(board);
  }

  Future<Directory> _canvasDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/canvas');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> _writeBoardFile(CanvasModel model) async {
    final encoded = jsonEncode(model.toJson());
    if (kIsWeb) {
      await _prefs.setString(_webBoardKey(model.id), encoded);
      return;
    }
    final dir = await _canvasDir();
    await File('${dir.path}/${model.id}.json').writeAsString(encoded);
  }

  Future<CanvasModel?> _readBoardFile(String id) async {
    String? raw;
    if (kIsWeb) {
      raw = _prefs.getString(_webBoardKey(id));
    } else {
      final dir = await _canvasDir();
      final f = File('${dir.path}/$id.json');
      if (await f.exists()) raw = await f.readAsString();
    }
    if (raw == null) return null;
    return CanvasModel.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }

  List<CanvasModel> _readIndex() {
    final raw = _prefs.getString(_indexKey);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => CanvasModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _saveIndex(List<CanvasModel> list) => _prefs.setString(
        _indexKey,
        jsonEncode(list.map((e) => e.toIndexJson()).toList()),
      );

  @override
  Stream<CanvasBoard> watch(String id) => _controllerFor(id).stream;

  @override
  Future<List<CanvasModel>> getBoards() async {
    var idx = _readIndex();
    if (_prefs.getString(_indexKey) == null) {
      idx = await _seedDemoBoards();
    }
    final full = <CanvasModel>[];
    for (final b in idx) {
      final f = await _readBoardFile(b.id);
      full.add(f ?? b);
    }
    full.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return full;
  }

  Future<List<CanvasModel>> _seedDemoBoards() async {
    final now = DateTime.now();
    final (tripNotes, tripNodes) = CanvasTemplates.seedFor('trip');
    final (studyNotes, studyNodes) = CanvasTemplates.seedFor('study');
    final (brainNotes, brainNodes) = CanvasTemplates.seedFor('brainstorm');
    final (bdayNotes, bdayNodes) = CanvasTemplates.seedFor('birthday');

    const members3 = [
      CanvasMember(id: 'me', name: 'You', role: CanvasRole.owner),
      CanvasMember(id: 'c2', name: 'Priya'),
      CanvasMember(id: 'c3', name: 'Arun'),
    ];
    const members2 = [
      CanvasMember(id: 'me', name: 'You', role: CanvasRole.owner),
      CanvasMember(id: 'c4', name: 'Deepa'),
    ];

    final routeStroke = StrokeItem(
      id: 'seed_route',
      points: const [
        Offset(120, 180),
        Offset(220, 140),
        Offset(340, 210),
        Offset(460, 160),
      ],
      color: CanvasColors.inkColors[1].toARGB32(),
      width: 6,
      tool: StrokeTool.pen,
    );

    final seeded = [
      CanvasModel(
        id: 'cv_seed_ooty',
        title: 'Ooty Trip Plan',
        templateId: 'trip',
        ownerId: 'me',
        members: members3,
        createdAt: now.subtract(const Duration(hours: 4)),
        updatedAt: now.subtract(const Duration(minutes: 25)),
        pinned: true,
        items: [routeStroke],
        notes: tripNotes,
        nodes: tripNodes,
      ),
      CanvasModel(
        id: 'cv_seed_study',
        title: 'Exam Study Planner',
        templateId: 'study',
        ownerId: 'me',
        members: members2,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        notes: studyNotes,
        nodes: studyNodes,
      ),
      CanvasModel(
        id: 'cv_seed_brain',
        title: 'App Brainstorm',
        templateId: 'brainstorm',
        ownerId: 'c2',
        members: members3,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 6)),
        notes: brainNotes,
        nodes: brainNodes,
      ),
      CanvasModel(
        id: 'cv_seed_bday',
        title: 'Birthday Party Ideas',
        templateId: 'birthday',
        ownerId: 'me',
        members: members3,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 1)),
        notes: bdayNotes,
        nodes: bdayNodes,
      ),
    ];

    for (final b in seeded) {
      await _writeBoardFile(b);
    }
    await _saveIndex(seeded);
    return seeded;
  }

  @override
  Future<CanvasModel> getBoard(String id) async {
    final fromFile = await _readBoardFile(id);
    if (fromFile != null) return fromFile;
    final fromIndex = _readIndex().where((b) => b.id == id).firstOrNull;
    if (fromIndex == null) throw const CacheException('Canvas not found.');
    return fromIndex;
  }

  @override
  Future<CanvasModel> createBoard({
    required String title,
    required String templateId,
    required List<CanvasMember> members,
  }) async {
    final now = DateTime.now();
    final idx = _readIndex();
    final (notes, nodes) = CanvasTemplates.seedFor(templateId);
    final tpl =
        CanvasTemplates.all.where((t) => t.id == templateId).firstOrNull;
    final resolvedTitle = title.trim().isNotEmpty
        ? title.trim()
        : (templateId != 'blank' && tpl != null
            ? tpl.title
            : 'Canvas ${idx.length + 1}');
    final board = CanvasModel(
      id: 'cv_${now.millisecondsSinceEpoch}',
      title: resolvedTitle,
      templateId: templateId,
      ownerId: 'me',
      members: [
        const CanvasMember(id: 'me', name: 'You', role: CanvasRole.owner),
        ...members.where((m) => m.id != 'me'),
      ],
      createdAt: now,
      updatedAt: now,
      notes: notes,
      nodes: nodes,
    );
    await _writeBoardFile(board);
    await _saveIndex([board, ...idx]);
    _emit(board);
    return board;
  }

  @override
  Future<CanvasModel> saveBoard(CanvasBoard board) async {
    final model = CanvasModel.fromEntity(
      board.copyWith(updatedAt: DateTime.now()),
    );
    await _writeBoardFile(model);
    final idx = _readIndex();
    final updated = [
      for (final b in idx) if (b.id == model.id) model else b,
    ];
    if (!idx.any((b) => b.id == model.id)) updated.insert(0, model);
    await _saveIndex(updated);
    _emit(model);
    return model;
  }

  @override
  Future<void> deleteBoard(String id) async {
    final idx = _readIndex();
    await _saveIndex(idx.where((b) => b.id != id).toList());
    await _prefs.remove(_versionsKey(id));
    await _prefs.remove(_chatKey(id));
    if (kIsWeb) {
      await _prefs.remove(_webBoardKey(id));
    } else {
      final dir = await _canvasDir();
      final f = File('${dir.path}/$id.json');
      if (await f.exists()) await f.delete();
    }
  }

  @override
  Future<CanvasModel> duplicateBoard(String id) async {
    final orig = await getBoard(id);
    final now = DateTime.now();
    final copy = CanvasModel(
      id: 'cv_${now.millisecondsSinceEpoch}',
      title: '${orig.title} (Copy)',
      templateId: orig.templateId,
      ownerId: 'me',
      members: orig.members,
      createdAt: now,
      updatedAt: now,
      background: orig.background,
      items: orig.items,
      notes: orig.notes,
      nodes: orig.nodes,
      comments: orig.comments,
      thumbnailPath: orig.thumbnailPath,
    );
    await _writeBoardFile(copy);
    final idx = _readIndex();
    await _saveIndex([copy, ...idx]);
    return copy;
  }

  @override
  Future<void> renameBoard(String id, String title) async {
    final board = await getBoard(id);
    await saveBoard(board.copyWith(title: title.trim()));
  }

  @override
  Future<List<CanvasVersion>> getVersions(String boardId) async {
    final raw = _prefs.getString(_versionsKey(boardId));
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).map((e) {
      final j = Map<String, dynamic>.from(e as Map);
      return CanvasVersion(
        id: j['id'] as String,
        boardId: j['boardId'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['createdAt'] as int),
        thumbnailPath: j['thumbnailPath'] as String?,
        json: j['json'] as String,
      );
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<CanvasVersion> saveVersion(CanvasBoard board) async {
    final model = CanvasModel.fromEntity(board);
    final v = CanvasVersion(
      id: 'ver_${DateTime.now().millisecondsSinceEpoch}',
      boardId: board.id,
      createdAt: DateTime.now(),
      thumbnailPath: board.thumbnailPath,
      json: jsonEncode(model.toJson()),
    );
    final existing = await getVersions(board.id);
    final next = [v, ...existing];
    if (next.length > 20) next.removeRange(20, next.length);
    await _prefs.setString(
      _versionsKey(board.id),
      jsonEncode([
        for (final ver in next)
          {
            'id': ver.id,
            'boardId': ver.boardId,
            'createdAt': ver.createdAt.millisecondsSinceEpoch,
            'thumbnailPath': ver.thumbnailPath,
            'json': ver.json,
          },
      ]),
    );
    return v;
  }

  @override
  Future<CanvasModel> restoreVersion(String boardId, String versionId) async {
    final current = await getBoard(boardId);
    await saveVersion(current); // snapshot current state first
    final versions = await getVersions(boardId);
    final target = versions.where((v) => v.id == versionId).firstOrNull;
    if (target == null) throw const CacheException('Version not found.');
    final restored = CanvasModel.fromJson(
      Map<String, dynamic>.from(jsonDecode(target.json) as Map),
    );
    return saveBoard(restored);
  }

  @override
  Future<void> addMember(String boardId, CanvasMember member) async {
    final board = await getBoard(boardId);
    if (board.members.any((m) => m.id == member.id)) return;
    await saveBoard(board.copyWith(members: [...board.members, member]));
  }

  @override
  Future<void> removeMember(String boardId, String memberId) async {
    final board = await getBoard(boardId);
    if (memberId == board.ownerId) return;
    await saveBoard(board.copyWith(
      members: board.members.where((m) => m.id != memberId).toList(),
    ));
  }

  @override
  Future<void> updateMemberRole(
    String boardId,
    String memberId,
    CanvasRole role,
  ) async {
    final board = await getBoard(boardId);
    await saveBoard(board.copyWith(
      members: [
        for (final m in board.members)
          m.id == memberId ? m.copyWith(role: role) : m,
      ],
    ));
  }

  @override
  Future<List<MessageModel>> getCanvasChat(String boardId) async {
    final raw = _prefs.getString(_chatKey(boardId));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => MessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<MessageModel> sendCanvasChat(
    String boardId,
    MessageEntity message,
  ) async {
    final model = MessageModel(
      id: message.id,
      conversationId: boardId,
      text: message.text,
      time: message.time,
      isMe: message.isMe,
      status: message.status,
      type: message.type,
      mediaPath: message.mediaPath,
      fileName: message.fileName,
      fileSize: message.fileSize,
      durationMs: message.durationMs,
      senderName: message.senderName,
    );
    final list = [...await getCanvasChat(boardId), model];
    await _prefs.setString(
      _chatKey(boardId),
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
    return model;
  }
}
