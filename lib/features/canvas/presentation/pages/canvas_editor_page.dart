import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/theme/canvas_colors.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_canvas.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_controller.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_toolbar.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/repositories/canvas_repository.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_editor_bloc.dart';
import 'package:namma_chat/features/canvas/presentation/widgets/canvas_home_view.dart';
import 'package:namma_chat/features/canvas/presentation/widgets/canvas_sheets.dart';
import 'package:namma_chat/injection_container.dart';

const double _kBoardSize = 3000;

class CanvasEditorPage extends StatefulWidget {
  const CanvasEditorPage({super.key, required this.boardId});
  final String boardId;

  @override
  State<CanvasEditorPage> createState() => _CanvasEditorPageState();
}

class _CanvasEditorPageState extends State<CanvasEditorPage> {
  final _canvasKey = GlobalKey<DrawingCanvasState>();
  final _transformCtrl = TransformationController();
  late final DrawingController _drawingCtrl;
  bool _drawMode = true;
  bool _syncingFromBloc = false;
  bool _initializedView = false;
  int _lastItemsHash = 0;

  @override
  void initState() {
    super.initState();
    _drawingCtrl = DrawingController()..addListener(_onDrawingChanged);
  }

  @override
  void dispose() {
    _drawingCtrl
      ..removeListener(_onDrawingChanged)
      ..dispose();
    _transformCtrl.dispose();
    super.dispose();
  }

  void _onDrawingChanged() {
    if (_syncingFromBloc) return;
    final board = context.read<CanvasEditorBloc>().state.board;
    if (board == null) return;
    final nextHash = Object.hashAll(_drawingCtrl.items);
    if (nextHash == _lastItemsHash) return;
    _lastItemsHash = nextHash;
    context.read<CanvasEditorBloc>().add(
          CanvasBoardUpdated(board.copyWith(items: _drawingCtrl.items)),
        );
  }

  void _syncBoard(CanvasBoard board) {
    final incomingHash = Object.hashAll(board.items);
    if (incomingHash != _lastItemsHash) {
      _syncingFromBloc = true;
      _lastItemsHash = incomingHash;
      _drawingCtrl.replaceItems(board.items, recordUndo: false);
      _syncingFromBloc = false;
    }
    if (!_initializedView) {
      _initializedView = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final size = MediaQuery.sizeOf(context);
        // Center on (420, 320) where templates/nodes start.
        final dx = -(420 - size.width / 2).clamp(0.0, _kBoardSize - size.width);
        final dy = -(320 - size.height / 2)
            .clamp(0.0, _kBoardSize - size.height);
        _transformCtrl.value = Matrix4.translationValues(dx, dy, 0);
      });
    }
  }

  Offset _boardCenter() {
    final size = MediaQuery.sizeOf(context);
    final inv = Matrix4.inverted(_transformCtrl.value);
    final p = MatrixUtils.transformPoint(
      inv,
      Offset(size.width / 2, size.height / 2),
    );
    return Offset(
      p.dx.clamp(120.0, _kBoardSize - 240.0),
      p.dy.clamp(120.0, _kBoardSize - 240.0),
    );
  }

  void _focusOn(double x, double y) {
    final size = MediaQuery.sizeOf(context);
    final dx = -(x - size.width / 2 + 80).clamp(0.0, _kBoardSize - size.width);
    final dy =
        -(y - size.height / 2 + 80).clamp(0.0, _kBoardSize - size.height);
    _transformCtrl.value = Matrix4.translationValues(dx, dy, 0);
  }

  void _updateBoard(CanvasBoard next) {
    context.read<CanvasEditorBloc>().add(CanvasBoardUpdated(next));
  }

  Future<void> _renameDialog(CanvasBoard board) async {
    final ctrl = TextEditingController(text: board.title);
    final next = await showAdaptiveDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: const Text('Rename canvas'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Canvas title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (next != null && next.isNotEmpty && mounted) {
      _updateBoard(board.copyWith(title: next));
    }
  }

  Future<void> _pickBackground(CanvasBoard board) async {
    final bg = await showModalBottomSheet<CanvasBackground>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = ctx.palette;
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Text(
                  'Background',
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                for (final b in CanvasBackground.values)
                  ListTile(
                    leading: Icon(
                      b == CanvasBackground.plain
                          ? Icons.crop_square_rounded
                          : b == CanvasBackground.dots
                              ? Icons.grain_rounded
                              : Icons.grid_on_rounded,
                    ),
                    title: Text(
                      b == CanvasBackground.plain
                          ? 'Plain'
                          : b == CanvasBackground.dots
                              ? 'Dotted'
                              : 'Grid',
                    ),
                    trailing: board.background == b
                        ? const Icon(Icons.check_rounded,
                            color: AppColors.lavenderDark)
                        : null,
                    onTap: () => Navigator.pop(ctx, b),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
    if (bg != null && mounted) {
      _updateBoard(board.copyWith(background: bg));
    }
  }

  void _addStickyNote(CanvasBoard board) {
    final center = _boardCenter();
    final note = StickyNote(
      id: 'sn_${DateTime.now().microsecondsSinceEpoch}',
      text: 'New note',
      colorIndex: board.notes.length % CanvasColors.stickyColors.length,
      x: center.dx - 85,
      y: center.dy - 65,
      authorId: 'me',
    );
    setState(() => _drawMode = false);
    _updateBoard(board.copyWith(notes: [...board.notes, note]));
    _editStickyNoteSheet(board.copyWith(notes: [...board.notes, note]), note);
  }

  void _addMindNode(CanvasBoard board, {String? parentId, Offset? at}) {
    final parent = parentId == null
        ? null
        : board.nodes.where((n) => n.id == parentId).firstOrNull;
    Offset pos;
    if (at != null) {
      pos = at;
    } else if (parent != null) {
      final siblingCount =
          board.nodes.where((n) => n.parentId == parent.id).length;
      final angle = (siblingCount * 0.9) - 0.6;
      pos = Offset(
        (parent.x + 190 * math.cos(angle)).clamp(80.0, _kBoardSize - 180.0),
        (parent.y + 130 * math.sin(angle)).clamp(80.0, _kBoardSize - 120.0),
      );
    } else {
      final c = _boardCenter();
      pos = Offset(c.dx - 70, c.dy - 26);
    }

    final node = MindNode(
      id: 'mn_${DateTime.now().microsecondsSinceEpoch}',
      text: board.nodes.isEmpty
          ? 'Main topic'
          : (parent != null ? 'Subtopic' : 'Idea'),
      parentId: parentId,
      x: pos.dx,
      y: pos.dy,
      colorIndex: board.nodes.length % CanvasColors.stickyColors.length,
    );
    setState(() => _drawMode = false);
    final nextBoard = board.copyWith(nodes: [...board.nodes, node]);
    _updateBoard(nextBoard);
    _editMindNodeDialog(nextBoard, node);
  }

  void _addCommentPin(CanvasBoard board, Offset pos) {
    final pin = CanvasComment(
      id: 'cm_${DateTime.now().microsecondsSinceEpoch}',
      x: pos.dx.clamp(40.0, _kBoardSize - 60.0),
      y: pos.dy.clamp(40.0, _kBoardSize - 60.0),
      authorId: 'me',
    );
    final nextBoard = board.copyWith(comments: [...board.comments, pin]);
    _updateBoard(nextBoard);
    _openCommentThreadSheet(nextBoard, pin);
  }

  Future<void> _editStickyNoteSheet(
      CanvasBoard board, StickyNote note) async {
    final ctrl = TextEditingController(text: note.text);
    final replyCtrl = TextEditingController();
    int colorIndex = note.colorIndex;
    bool pinned = note.pinned;
    List<NoteReply> replies = List.of(note.replies);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final p = ctx.palette;
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Sticky note',
                            style: Theme.of(ctx)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: pinned ? 'Unpin' : 'Pin to top',
                            icon: Icon(
                              pinned
                                  ? Icons.push_pin_rounded
                                  : Icons.push_pin_outlined,
                              color: pinned ? AppColors.lavenderDark : null,
                            ),
                            onPressed: () => setSheet(() => pinned = !pinned),
                          ),
                          IconButton(
                            tooltip: 'Delete note',
                            icon: Icon(Icons.delete_outline, color: p.danger),
                            onPressed: () {
                              Navigator.pop(ctx);
                              final current = context
                                  .read<CanvasEditorBloc>()
                                  .state
                                  .board;
                              if (current == null) return;
                              _updateBoard(
                                current.copyWith(
                                  notes: current.notes
                                      .where((n) => n.id != note.id)
                                      .toList(),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: ctrl,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: CanvasColors.stickyAt(colorIndex),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        style: const TextStyle(color: AppColors.ink),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: List.generate(
                          CanvasColors.stickyColors.length,
                          (i) => Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: GestureDetector(
                              onTap: () => setSheet(() => colorIndex = i),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: CanvasColors.stickyAt(i),
                                  border: Border.all(
                                    color: colorIndex == i
                                        ? AppColors.lavenderDark
                                        : p.border,
                                    width: colorIndex == i ? 2.5 : 1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (replies.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Replies',
                          style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                                color: p.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 6),
                        ...replies.map(
                          (r) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${r.authorName}: ${r.text}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: replyCtrl,
                              decoration: const InputDecoration(
                                hintText: 'Add a reply...',
                                isDense: true,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.send_rounded,
                                color: AppColors.lavenderDark),
                            onPressed: () {
                              final t = replyCtrl.text.trim();
                              if (t.isEmpty) return;
                              replyCtrl.clear();
                              setSheet(() {
                                replies = [
                                  ...replies,
                                  NoteReply(
                                    id: 'nr_${DateTime.now().microsecondsSinceEpoch}',
                                    authorId: 'me',
                                    authorName: 'You',
                                    text: t,
                                    time: DateTime.now(),
                                  ),
                                ];
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          final current =
                              context.read<CanvasEditorBloc>().state.board;
                          if (current == null) return;
                          _updateBoard(
                            current.copyWith(
                              notes: current.notes
                                  .map((n) => n.id == note.id
                                      ? n.copyWith(
                                          text: ctrl.text.trim().isEmpty
                                              ? n.text
                                              : ctrl.text.trim(),
                                          colorIndex: colorIndex,
                                          pinned: pinned,
                                          replies: replies,
                                        )
                                      : n)
                                  .toList(),
                            ),
                          );
                        },
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editMindNodeDialog(CanvasBoard board, MindNode node) async {
    final ctrl = TextEditingController(text: node.text);
    final isCentral = board.nodes.isNotEmpty && board.nodes.first.id == node.id;
    await showAdaptiveDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(isCentral ? 'Central topic' : 'Mind map node'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Topic text'),
        ),
        actions: [
          if (!isCentral)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                final current = context.read<CanvasEditorBloc>().state.board;
                if (current == null) return;
                _updateBoard(
                  current.copyWith(
                    nodes: current.nodes
                        .where((n) => n.id != node.id && n.parentId != node.id)
                        .toList(),
                  ),
                );
              },
              child: Text('Delete', style: TextStyle(color: ctx.palette.danger)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              final t = ctrl.text.trim();
              if (t.isEmpty) return;
              final current = context.read<CanvasEditorBloc>().state.board;
              if (current == null) return;
              _updateBoard(
                current.copyWith(
                  nodes: current.nodes
                      .map((n) => n.id == node.id ? n.copyWith(text: t) : n)
                      .toList(),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _openCommentThreadSheet(
      CanvasBoard board, CanvasComment pin) async {
    final replyCtrl = TextEditingController();
    List<NoteReply> thread = List.of(pin.thread);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final p = ctx.palette;
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.comment_outlined,
                            color: AppColors.lavenderDark),
                        const SizedBox(width: 8),
                        Text(
                          'Comment pin',
                          style: Theme.of(ctx)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: p.danger),
                          onPressed: () {
                            Navigator.pop(ctx);
                            final current =
                                context.read<CanvasEditorBloc>().state.board;
                            if (current == null) return;
                            _updateBoard(
                              current.copyWith(
                                comments: current.comments
                                    .where((c) => c.id != pin.id)
                                    .toList(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (thread.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No comments yet. Add a note for your team.',
                          style: TextStyle(color: p.textSecondary),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: thread.length,
                          itemBuilder: (_, i) {
                            final r = thread[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppAvatar(name: r.authorName, size: 28),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          r.authorName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(r.text),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: replyCtrl,
                            autofocus: thread.isEmpty,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Write a comment...',
                              isDense: true,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.send_rounded,
                              color: AppColors.lavenderDark),
                          onPressed: () {
                            final t = replyCtrl.text.trim();
                            if (t.isEmpty) return;
                            replyCtrl.clear();
                            final nextReply = NoteReply(
                              id: 'cr_${DateTime.now().microsecondsSinceEpoch}',
                              authorId: 'me',
                              authorName: 'You',
                              text: t,
                              time: DateTime.now(),
                            );
                            setSheet(() => thread = [...thread, nextReply]);
                            final current =
                                context.read<CanvasEditorBloc>().state.board;
                            if (current == null) return;
                            _updateBoard(
                              current.copyWith(
                                comments: current.comments
                                    .map((c) => c.id == pin.id
                                        ? c.copyWith(thread: thread)
                                        : c)
                                    .toList(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CanvasEditorBloc, CanvasEditorState>(
      listener: (context, state) {
        if (state.board != null) {
          _syncBoard(state.board!);
        }
        if (state.errorMessage != null) {
          AppSnackBar.show(context, state.errorMessage!, isError: true);
        }
      },
      builder: (context, state) {
        final board = state.board;
        if (state.loading || board == null) {
          return const DarkHeaderScaffold(
            title: 'Canvas',
            showBack: true,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final pinnedNotes = board.notes.where((n) => n.pinned).toList();
        final drawingFriend =
            state.friends.where((f) => f.isDrawing).firstOrNull;
        final repo = sl<CanvasRepository>();

        return DarkHeaderScaffold(
          title: board.title,
          subtitle: state.saving ? 'Saving...' : 'Saved',
          showBack: true,
          actions: [
            DarkHeaderButton(
              icon: Icons.edit_outlined,
              tooltip: 'Rename canvas',
              onPressed: () => _renameDialog(board),
            ),
            const SizedBox(width: 8),
            DarkHeaderButton(
              icon: Icons.chat_bubble_outline_rounded,
              tooltip: 'Canvas chat',
              onPressed: () => showCanvasChatSheet(context, board.id, repo),
            ),
            PopupMenuButton<String>(
              icon: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cream.withValues(alpha: 0.1),
                ),
                child: const Icon(
                  Icons.more_vert_rounded,
                  color: AppColors.cream,
                  size: 20,
                ),
              ),
              onSelected: (v) async {
                switch (v) {
                  case 'members':
                    showCanvasMembersSheet(context, board, repo);
                  case 'history':
                    await context.push('/canvas/${board.id}/history');
                    if (context.mounted) {
                      context
                          .read<CanvasEditorBloc>()
                          .add(CanvasEditorStarted(board.id));
                    }
                  case 'export':
                    showCanvasExportSheet(context, board, _canvasKey);
                  case 'share':
                    showShareCanvasToChat(context, board);
                  case 'bg':
                    await _pickBackground(board);
                  case 'sim':
                    context
                        .read<CanvasEditorBloc>()
                        .add(const CanvasSimulationToggled());
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'members', child: Text('Members')),
                const PopupMenuItem(value: 'history', child: Text('History')),
                const PopupMenuItem(value: 'export', child: Text('Export')),
                const PopupMenuItem(
                    value: 'share', child: Text('Share to chat')),
                const PopupMenuItem(value: 'bg', child: Text('Background')),
                PopupMenuItem(
                  value: 'sim',
                  child: Text(
                    state.simulating
                        ? 'Stop simulated friends'
                        : 'Simulate friends',
                  ),
                ),
              ],
            ),
          ],
          bottomHeader: Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Row(
              children: [
                ...board.members.take(5).map(
                      (m) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: state.simulating
                                  ? AppColors.online
                                  : AppColors.lavender,
                              width: 1.5,
                            ),
                          ),
                          child: AppAvatar(name: m.name, size: 24),
                        ),
                      ),
                    ),
                if (drawingFriend != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.cream.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${drawingFriend.name} is drawing...',
                      style: const TextStyle(
                        color: AppColors.cream,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          body: Stack(
            children: [
              Column(
                children: [
                  if (pinnedNotes.isNotEmpty)
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: context.palette.surfaceAlt,
                        border: Border(
                          bottom: BorderSide(color: context.palette.border),
                        ),
                      ),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: pinnedNotes.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final n = pinnedNotes[i];
                          return ActionChip(
                            avatar: const Icon(Icons.push_pin_rounded,
                                size: 14, color: AppColors.lavenderDark),
                            label: Text(
                              n.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () => _focusOn(n.x, n.y),
                          );
                        },
                      ),
                    ),
                  Expanded(
                    child: GestureDetector(
                      onLongPressStart: (details) {
                        final inv = Matrix4.inverted(_transformCtrl.value);
                        final pos = MatrixUtils.transformPoint(
                          inv,
                          details.localPosition,
                        );
                        HapticFeedback.lightImpact();
                        _showEmptySpaceMenu(board, pos);
                      },
                      child: InteractiveViewer(
                        transformationController: _transformCtrl,
                        constrained: false,
                        boundaryMargin: const EdgeInsets.all(400),
                        minScale: 0.25,
                        maxScale: 3.0,
                        panEnabled: !_drawMode,
                        scaleEnabled: true,
                        child: SizedBox(
                          width: _kBoardSize,
                          height: _kBoardSize,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _BoardBackgroundPainter(
                                    board.background,
                                  ),
                                ),
                              ),
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _MindMapLinesPainter(board.nodes),
                                ),
                              ),
                              Positioned.fill(
                                child: DrawingCanvas(
                                  key: _canvasKey,
                                  controller: _drawingCtrl,
                                  enabled: _drawMode,
                                ),
                              ),
                              for (final note in board.notes)
                                _StickyNoteWidget(
                                  note: note,
                                  onTap: () => _editStickyNoteSheet(board, note),
                                  onDragEnd: (dx, dy) {
                                    _updateBoard(
                                      board.copyWith(
                                        notes: board.notes
                                            .map((n) => n.id == note.id
                                                ? n.copyWith(
                                                    x: (n.x + dx).clamp(
                                                        0.0, _kBoardSize - n.w),
                                                    y: (n.y + dy).clamp(
                                                        0.0, _kBoardSize - n.h),
                                                  )
                                                : n)
                                            .toList(),
                                      ),
                                    );
                                  },
                                ),
                              for (int i = 0; i < board.nodes.length; i++)
                                _MindNodeWidget(
                                  node: board.nodes[i],
                                  isCentral: i == 0,
                                  onTap: () =>
                                      _editMindNodeDialog(board, board.nodes[i]),
                                  onLongPress: () {
                                    HapticFeedback.lightImpact();
                                    _addMindNode(
                                      board,
                                      parentId: board.nodes[i].id,
                                    );
                                  },
                                  onDragEnd: (dx, dy) {
                                    final target = board.nodes[i];
                                    _updateBoard(
                                      board.copyWith(
                                        nodes: board.nodes
                                            .map((n) => n.id == target.id
                                                ? n.copyWith(
                                                    x: (n.x + dx).clamp(
                                                        0.0, _kBoardSize - 160),
                                                    y: (n.y + dy).clamp(
                                                        0.0, _kBoardSize - 60),
                                                  )
                                                : n)
                                            .toList(),
                                      ),
                                    );
                                  },
                                ),
                              for (final pin in board.comments)
                                Positioned(
                                  left: pin.x,
                                  top: pin.y,
                                  child: GestureDetector(
                                    onTap: () =>
                                        _openCommentThreadSheet(board, pin),
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.lavenderDark,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.ink
                                                .withValues(alpha: 0.2),
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.comment_rounded,
                                            color: AppColors.cream,
                                            size: 16,
                                          ),
                                          if (pin.thread.isNotEmpty) ...[
                                            const SizedBox(width: 2),
                                            Text(
                                              '${pin.thread.length}',
                                              style: const TextStyle(
                                                color: AppColors.cream,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              for (final f in state.friends)
                                AnimatedPositioned(
                                  duration: const Duration(milliseconds: 900),
                                  curve: Curves.easeInOut,
                                  left: f.position.dx,
                                  top: f.position.dy,
                                  child: IgnorePointer(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          Icons.near_me_rounded,
                                          color: f.color,
                                          size: 20,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: f.color,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            f.name,
                                            style: const TextStyle(
                                              color: AppColors.cream,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              // Top-right undo / redo + zoom chip
              Positioned(
                top: 10,
                right: 12,
                child: ListenableBuilder(
                  listenable: Listenable.merge([_drawingCtrl, _transformCtrl]),
                  builder: (_, __) {
                    final zoom = (_transformCtrl.value.getMaxScaleOnAxis() * 100)
                        .round();
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: context.palette.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: context.palette.border),
                          ),
                          child: Text(
                            '$zoom%',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Material(
                          color: context.palette.surface,
                          shape: const CircleBorder(),
                          child: IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Undo',
                            icon: const Icon(Icons.undo_rounded, size: 18),
                            onPressed:
                                _drawingCtrl.canUndo ? _drawingCtrl.undo : null,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Material(
                          color: context.palette.surface,
                          shape: const CircleBorder(),
                          child: IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Redo',
                            icon: const Icon(Icons.redo_rounded, size: 18),
                            onPressed:
                                _drawingCtrl.canRedo ? _drawingCtrl.redo : null,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              // Bottom floating toolbar
              Positioned(
                left: 12,
                right: 12,
                bottom: 14,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _ModeSwitchPill(
                            drawMode: _drawMode,
                            onChanged: (d) => setState(() => _drawMode = d),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_drawMode)
                        DrawingToolbar(controller: _drawingCtrl)
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.surface,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: context.palette.border),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.ink.withValues(alpha: 0.1),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ActionChip(
                                avatar: const Icon(Icons.sticky_note_2_outlined,
                                    size: 18),
                                label: const Text('Sticky note'),
                                onPressed: () => _addStickyNote(board),
                              ),
                              const SizedBox(width: 8),
                              ActionChip(
                                avatar: const Icon(Icons.hub_outlined, size: 18),
                                label: const Text('Mind node'),
                                onPressed: () => _addMindNode(board),
                              ),
                              const SizedBox(width: 8),
                              ActionChip(
                                avatar: const Icon(
                                    Icons.add_comment_outlined,
                                    size: 18),
                                label: const Text('Comment'),
                                onPressed: () =>
                                    _addCommentPin(board, _boardCenter()),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showEmptySpaceMenu(CanvasBoard board, Offset pos) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final p = ctx.palette;
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.add_comment_outlined),
                  title: const Text('Comment here'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _addCommentPin(board, pos);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.sticky_note_2_outlined),
                  title: const Text('Sticky note here'),
                  onTap: () {
                    Navigator.pop(ctx);
                    final note = StickyNote(
                      id: 'sn_${DateTime.now().microsecondsSinceEpoch}',
                      text: 'New note',
                      colorIndex:
                          board.notes.length % CanvasColors.stickyColors.length,
                      x: pos.dx.clamp(0.0, _kBoardSize - 170),
                      y: pos.dy.clamp(0.0, _kBoardSize - 130),
                      authorId: 'me',
                    );
                    final next = board.copyWith(notes: [...board.notes, note]);
                    _updateBoard(next);
                    _editStickyNoteSheet(next, note);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.hub_outlined),
                  title: const Text('Mind node here'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _addMindNode(board, at: pos);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ModeSwitchPill extends StatelessWidget {
  const _ModeSwitchPill({required this.drawMode, required this.onChanged});
  final bool drawMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PillBtn(
            label: 'Draw',
            icon: Icons.brush_rounded,
            selected: drawMode,
            onTap: () => onChanged(true),
            border: p.border,
          ),
          _PillBtn(
            label: 'Add',
            icon: Icons.add_box_outlined,
            selected: !drawMode,
            onTap: () => onChanged(false),
            border: p.border,
          ),
        ],
      ),
    );
  }
}

class _PillBtn extends StatelessWidget {
  const _PillBtn({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.border,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.lavender : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppColors.ink : AppColors.cream,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.ink : AppColors.cream,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StickyNoteWidget extends StatefulWidget {
  const _StickyNoteWidget({
    required this.note,
    required this.onTap,
    required this.onDragEnd,
  });

  final StickyNote note;
  final VoidCallback onTap;
  final void Function(double dx, double dy) onDragEnd;

  @override
  State<_StickyNoteWidget> createState() => _StickyNoteWidgetState();
}

class _StickyNoteWidgetState extends State<_StickyNoteWidget> {
  double _dx = 0;
  double _dy = 0;

  @override
  Widget build(BuildContext context) {
    final n = widget.note;
    return Positioned(
      left: n.x + _dx,
      top: n.y + _dy,
      child: GestureDetector(
        onTap: widget.onTap,
        onPanUpdate: (d) => setState(() {
          _dx += d.delta.dx;
          _dy += d.delta.dy;
        }),
        onPanEnd: (_) {
          final dx = _dx;
          final dy = _dy;
          setState(() {
            _dx = 0;
            _dy = 0;
          });
          widget.onDragEnd(dx, dy);
        },
        child: Container(
          width: n.w,
          constraints: BoxConstraints(minHeight: n.h),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: CanvasColors.stickyAt(n.colorIndex),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (n.pinned || n.replies.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      if (n.pinned)
                        const Icon(Icons.push_pin_rounded,
                            size: 13, color: AppColors.lavenderDark),
                      const Spacer(),
                      if (n.replies.isNotEmpty)
                        Text(
                          '${n.replies.length} 💬',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.inkSoft,
                          ),
                        ),
                    ],
                  ),
                ),
              Text(
                n.text,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MindNodeWidget extends StatefulWidget {
  const _MindNodeWidget({
    required this.node,
    required this.isCentral,
    required this.onTap,
    required this.onLongPress,
    required this.onDragEnd,
  });

  final MindNode node;
  final bool isCentral;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final void Function(double dx, double dy) onDragEnd;

  @override
  State<_MindNodeWidget> createState() => _MindNodeWidgetState();
}

class _MindNodeWidgetState extends State<_MindNodeWidget> {
  double _dx = 0;
  double _dy = 0;

  @override
  Widget build(BuildContext context) {
    final n = widget.node;
    return Positioned(
      left: n.x + _dx,
      top: n.y + _dy,
      child: GestureDetector(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        onPanUpdate: (d) => setState(() {
          _dx += d.delta.dx;
          _dy += d.delta.dy;
        }),
        onPanEnd: (_) {
          final dx = _dx;
          final dy = _dy;
          setState(() {
            _dx = 0;
            _dy = 0;
          });
          widget.onDragEnd(dx, dy);
        },
        child: Container(
          constraints: const BoxConstraints(minWidth: 110, maxWidth: 180),
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCentral ? 18 : 14,
            vertical: widget.isCentral ? 12 : 9,
          ),
          decoration: BoxDecoration(
            color: widget.isCentral
                ? AppColors.lavenderDark
                : CanvasColors.stickyAt(n.colorIndex),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.lavenderDark.withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.1),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            n.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: widget.isCentral ? AppColors.cream : AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: widget.isCentral ? 14 : 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _BoardBackgroundPainter extends CustomPainter {
  const _BoardBackgroundPainter(this.bg);
  final CanvasBackground bg;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.surface,
    );
    if (bg == CanvasBackground.plain) return;

    final paint = Paint()
      ..color = AppColors.tan.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    const step = 32.0;

    if (bg == CanvasBackground.dots) {
      for (double x = step; x < size.width; x += step) {
        for (double y = step; y < size.height; y += step) {
          canvas.drawCircle(Offset(x, y), 1.3, paint);
        }
      }
    } else {
      for (double x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (double y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_BoardBackgroundPainter old) => old.bg != bg;
}

class _MindMapLinesPainter extends CustomPainter {
  const _MindMapLinesPainter(this.nodes);
  final List<MindNode> nodes;

  @override
  void paint(Canvas canvas, Size size) {
    final byId = {for (final n in nodes) n.id: n};
    final paint = Paint()
      ..color = AppColors.lavenderDark.withValues(alpha: 0.55)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    for (final n in nodes) {
      if (n.parentId == null) continue;
      final parent = byId[n.parentId];
      if (parent == null) continue;
      final p1 = Offset(parent.x + 65, parent.y + 22);
      final p2 = Offset(n.x + 60, n.y + 20);
      final midX = (p1.dx + p2.dx) / 2;
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..cubicTo(midX, p1.dy, midX, p2.dy, p2.dx, p2.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_MindMapLinesPainter old) => old.nodes != nodes;
}
