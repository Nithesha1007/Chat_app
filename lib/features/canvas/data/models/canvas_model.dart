import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';

class CanvasModel extends CanvasBoard {
  const CanvasModel({
    required super.id,
    required super.title,
    super.templateId,
    required super.ownerId,
    super.members,
    required super.createdAt,
    required super.updatedAt,
    super.background,
    super.items,
    super.notes,
    super.nodes,
    super.comments,
    super.thumbnailPath,
    super.pinned,
  });

  factory CanvasModel.fromEntity(CanvasBoard b) => CanvasModel(
        id: b.id,
        title: b.title,
        templateId: b.templateId,
        ownerId: b.ownerId,
        members: b.members,
        createdAt: b.createdAt,
        updatedAt: b.updatedAt,
        background: b.background,
        items: b.items,
        notes: b.notes,
        nodes: b.nodes,
        comments: b.comments,
        thumbnailPath: b.thumbnailPath,
        pinned: b.pinned,
      );

  factory CanvasModel.fromJson(Map<String, dynamic> json) => CanvasModel(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? 'Untitled',
        templateId: (json['templateId'] as String?) ?? 'blank',
        ownerId: (json['ownerId'] as String?) ?? 'me',
        members: ((json['members'] as List?) ?? const [])
            .map((e) => _memberFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (json['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (json['updatedAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ),
        background: CanvasBackground.values.firstWhere(
          (b) => b.name == json['background'],
          orElse: () => CanvasBackground.dots,
        ),
        items: ((json['items'] as List?) ?? const [])
            .map((e) => DrawingItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        notes: ((json['notes'] as List?) ?? const [])
            .map((e) => _noteFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        nodes: ((json['nodes'] as List?) ?? const [])
            .map((e) => _nodeFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        comments: ((json['comments'] as List?) ?? const [])
            .map((e) => _commentFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        thumbnailPath: json['thumbnailPath'] as String?,
        pinned: (json['pinned'] as bool?) ?? false,
      );

  Map<String, dynamic> toIndexJson() => {
        'id': id,
        'title': title,
        'templateId': templateId,
        'ownerId': ownerId,
        'members': [for (final m in members) _memberToJson(m)],
        'createdAt': createdAt.millisecondsSinceEpoch,
        'updatedAt': updatedAt.millisecondsSinceEpoch,
        'background': background.name,
        'thumbnailPath': thumbnailPath,
        if (pinned) 'pinned': pinned,
      };

  Map<String, dynamic> toJson() => {
        ...toIndexJson(),
        'items': [for (final item in items) item.toJson()],
        'notes': [for (final n in notes) _noteToJson(n)],
        'nodes': [for (final n in nodes) _nodeToJson(n)],
        'comments': [for (final c in comments) _commentToJson(c)],
      };

  static CanvasMember _memberFromJson(Map<String, dynamic> j) => CanvasMember(
        id: j['id'] as String,
        name: j['name'] as String,
        role: CanvasRole.values.firstWhere(
          (r) => r.name == j['role'],
          orElse: () => CanvasRole.editor,
        ),
      );

  static Map<String, dynamic> _memberToJson(CanvasMember m) => {
        'id': m.id,
        'name': m.name,
        'role': m.role.name,
      };

  static NoteReply _replyFromJson(Map<String, dynamic> j) => NoteReply(
        id: j['id'] as String,
        authorId: j['authorId'] as String,
        authorName: (j['authorName'] as String?) ?? 'Member',
        text: j['text'] as String,
        time: DateTime.fromMillisecondsSinceEpoch(
          (j['time'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ),
      );

  static Map<String, dynamic> _replyToJson(NoteReply r) => {
        'id': r.id,
        'authorId': r.authorId,
        'authorName': r.authorName,
        'text': r.text,
        'time': r.time.millisecondsSinceEpoch,
      };

  static StickyNote _noteFromJson(Map<String, dynamic> j) => StickyNote(
        id: j['id'] as String,
        text: (j['text'] as String?) ?? '',
        colorIndex: (j['colorIndex'] as int?) ?? 0,
        x: ((j['x'] as num?) ?? 100).toDouble(),
        y: ((j['y'] as num?) ?? 100).toDouble(),
        w: ((j['w'] as num?) ?? 170).toDouble(),
        h: ((j['h'] as num?) ?? 130).toDouble(),
        pinned: (j['pinned'] as bool?) ?? false,
        authorId: (j['authorId'] as String?) ?? 'me',
        replies: ((j['replies'] as List?) ?? const [])
            .map((e) => _replyFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  static Map<String, dynamic> _noteToJson(StickyNote n) => {
        'id': n.id,
        'text': n.text,
        'colorIndex': n.colorIndex,
        'x': n.x,
        'y': n.y,
        'w': n.w,
        'h': n.h,
        'pinned': n.pinned,
        'authorId': n.authorId,
        'replies': [for (final r in n.replies) _replyToJson(r)],
      };

  static MindNode _nodeFromJson(Map<String, dynamic> j) => MindNode(
        id: j['id'] as String,
        text: (j['text'] as String?) ?? '',
        parentId: j['parentId'] as String?,
        x: ((j['x'] as num?) ?? 200).toDouble(),
        y: ((j['y'] as num?) ?? 200).toDouble(),
        colorIndex: (j['colorIndex'] as int?) ?? 1,
      );

  static Map<String, dynamic> _nodeToJson(MindNode n) => {
        'id': n.id,
        'text': n.text,
        'parentId': n.parentId,
        'x': n.x,
        'y': n.y,
        'colorIndex': n.colorIndex,
      };

  static CanvasComment _commentFromJson(Map<String, dynamic> j) => CanvasComment(
        id: j['id'] as String,
        x: ((j['x'] as num?) ?? 100).toDouble(),
        y: ((j['y'] as num?) ?? 100).toDouble(),
        authorId: (j['authorId'] as String?) ?? 'me',
        thread: ((j['thread'] as List?) ?? const [])
            .map((e) => _replyFromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  static Map<String, dynamic> _commentToJson(CanvasComment c) => {
        'id': c.id,
        'x': c.x,
        'y': c.y,
        'authorId': c.authorId,
        'thread': [for (final r in c.thread) _replyToJson(r)],
      };
}
