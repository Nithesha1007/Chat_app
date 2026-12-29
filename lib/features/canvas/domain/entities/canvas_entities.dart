import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';

enum CanvasRole { owner, editor, viewer }

enum CanvasBackground { plain, dots, grid }

class CanvasMember extends Equatable {
  const CanvasMember({
    required this.id,
    required this.name,
    this.role = CanvasRole.editor,
  });

  final String id;
  final String name;
  final CanvasRole role;

  CanvasMember copyWith({CanvasRole? role}) =>
      CanvasMember(id: id, name: name, role: role ?? this.role);

  @override
  List<Object?> get props => [id, name, role];
}

class NoteReply extends Equatable {
  const NoteReply({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.text,
    required this.time,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String text;
  final DateTime time;

  @override
  List<Object?> get props => [id, authorId, authorName, text, time];
}

class StickyNote extends Equatable {
  const StickyNote({
    required this.id,
    required this.text,
    this.colorIndex = 0,
    required this.x,
    required this.y,
    this.w = 170,
    this.h = 130,
    this.pinned = false,
    required this.authorId,
    this.replies = const [],
  });

  final String id;
  final String text;
  final int colorIndex;
  final double x;
  final double y;
  final double w;
  final double h;
  final bool pinned;
  final String authorId;
  final List<NoteReply> replies;

  StickyNote copyWith({
    String? text,
    int? colorIndex,
    double? x,
    double? y,
    bool? pinned,
    List<NoteReply>? replies,
  }) =>
      StickyNote(
        id: id,
        text: text ?? this.text,
        colorIndex: colorIndex ?? this.colorIndex,
        x: x ?? this.x,
        y: y ?? this.y,
        w: w,
        h: h,
        pinned: pinned ?? this.pinned,
        authorId: authorId,
        replies: replies ?? this.replies,
      );

  @override
  List<Object?> get props =>
      [id, text, colorIndex, x, y, w, h, pinned, authorId, replies];
}

class MindNode extends Equatable {
  const MindNode({
    required this.id,
    required this.text,
    this.parentId,
    required this.x,
    required this.y,
    this.colorIndex = 1,
  });

  final String id;
  final String text;
  final String? parentId;
  final double x;
  final double y;
  final int colorIndex;

  MindNode copyWith({String? text, double? x, double? y, int? colorIndex}) =>
      MindNode(
        id: id,
        text: text ?? this.text,
        parentId: parentId,
        x: x ?? this.x,
        y: y ?? this.y,
        colorIndex: colorIndex ?? this.colorIndex,
      );

  @override
  List<Object?> get props => [id, text, parentId, x, y, colorIndex];
}

class CanvasComment extends Equatable {
  const CanvasComment({
    required this.id,
    required this.x,
    required this.y,
    required this.authorId,
    this.thread = const [],
  });

  final String id;
  final double x;
  final double y;
  final String authorId;
  final List<NoteReply> thread;

  CanvasComment copyWith({List<NoteReply>? thread}) => CanvasComment(
        id: id,
        x: x,
        y: y,
        authorId: authorId,
        thread: thread ?? this.thread,
      );

  @override
  List<Object?> get props => [id, x, y, authorId, thread];
}

class CanvasBoard extends Equatable {
  const CanvasBoard({
    required this.id,
    required this.title,
    this.templateId = 'blank',
    required this.ownerId,
    this.members = const [],
    required this.createdAt,
    required this.updatedAt,
    this.background = CanvasBackground.dots,
    this.items = const [],
    this.notes = const [],
    this.nodes = const [],
    this.comments = const [],
    this.thumbnailPath,
    this.pinned = false,
  });

  final String id;
  final String title;
  final String templateId;
  final String ownerId;
  final List<CanvasMember> members;
  final DateTime createdAt;
  final DateTime updatedAt;
  final CanvasBackground background;
  final List<DrawingItem> items;
  final List<StickyNote> notes;
  final List<MindNode> nodes;
  final List<CanvasComment> comments;
  final String? thumbnailPath;
  final bool pinned;

  CanvasBoard copyWith({
    String? title,
    List<CanvasMember>? members,
    DateTime? updatedAt,
    CanvasBackground? background,
    List<DrawingItem>? items,
    List<StickyNote>? notes,
    List<MindNode>? nodes,
    List<CanvasComment>? comments,
    String? thumbnailPath,
    bool? pinned,
  }) =>
      CanvasBoard(
        id: id,
        title: title ?? this.title,
        templateId: templateId,
        ownerId: ownerId,
        members: members ?? this.members,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        background: background ?? this.background,
        items: items ?? this.items,
        notes: notes ?? this.notes,
        nodes: nodes ?? this.nodes,
        comments: comments ?? this.comments,
        thumbnailPath: thumbnailPath ?? this.thumbnailPath,
        pinned: pinned ?? this.pinned,
      );

  @override
  List<Object?> get props => [
        id,
        title,
        templateId,
        ownerId,
        members,
        createdAt,
        updatedAt,
        background,
        items,
        notes,
        nodes,
        comments,
        thumbnailPath,
        pinned,
      ];
}

class CanvasVersion extends Equatable {
  const CanvasVersion({
    required this.id,
    required this.boardId,
    required this.createdAt,
    this.thumbnailPath,
    required this.json,
  });

  final String id;
  final String boardId;
  final DateTime createdAt;
  final String? thumbnailPath;
  final String json;

  @override
  List<Object?> get props => [id, boardId, createdAt, thumbnailPath, json];
}
