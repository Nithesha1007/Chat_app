import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_canvas.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/core/widgets/message_bubble.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/repositories/canvas_repository.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/presentation/services/attachment_picker.dart';
import 'package:namma_chat/features/chat/presentation/widgets/attach_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/message_attachment_view.dart';
import 'package:namma_chat/features/chat/presentation/widgets/voice_recorder_bar.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

// ─── MEMBERS SHEET ───────────────────────────────────────────────────────────

void showCanvasMembersSheet(
  BuildContext context,
  CanvasBoard board,
  CanvasRepository repo,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MembersSheet(board: board, repo: repo),
  );
}

class _MembersSheet extends StatefulWidget {
  const _MembersSheet({required this.board, required this.repo});
  final CanvasBoard board;
  final CanvasRepository repo;

  @override
  State<_MembersSheet> createState() => _MembersSheetState();
}

class _MembersSheetState extends State<_MembersSheet> {
  late CanvasBoard _board = widget.board;

  bool get _isOwner => _board.ownerId == 'me';

  Future<void> _addMember(String id, String name) async {
    final m = CanvasMember(id: id, name: name, role: CanvasRole.editor);
    await widget.repo.addMember(_board.id, m);
    if (!mounted) return;
    setState(() {
      _board = _board.copyWith(members: [..._board.members, m]);
    });
  }

  Future<void> _removeMember(String id) async {
    await widget.repo.removeMember(_board.id, id);
    if (!mounted) return;
    setState(() {
      _board = _board.copyWith(
        members: _board.members.where((m) => m.id != id).toList(),
      );
    });
  }

  Future<void> _changeRole(String id, CanvasRole role) async {
    await widget.repo.updateMemberRole(_board.id, id, role);
    if (!mounted) return;
    setState(() {
      _board = _board.copyWith(
        members: _board.members
            .map((m) => m.id == id ? m.copyWith(role: role) : m)
            .toList(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final contacts = context.watch<ContactsBloc>().state.contacts;
    final memberIds = _board.members.map((m) => m.id).toSet();
    final available = contacts.where((c) => !memberIds.contains(c.id)).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, ctrl) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  Text(
                    'Canvas members',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    '${_board.members.length}',
                    style: TextStyle(color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ..._board.members.map((m) {
                    final isMe = m.id == 'me' || m.role == CanvasRole.owner;
                    return ListTile(
                      leading: AppAvatar(name: m.name, size: 40),
                      title: Text(
                        m.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(m.role.name),
                      trailing: (_isOwner && !isMe)
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DropdownButton<CanvasRole>(
                                  value: m.role,
                                  underline: const SizedBox.shrink(),
                                  items: const [
                                    DropdownMenuItem(
                                      value: CanvasRole.editor,
                                      child: Text('Editor'),
                                    ),
                                    DropdownMenuItem(
                                      value: CanvasRole.viewer,
                                      child: Text('Viewer'),
                                    ),
                                  ],
                                  onChanged: (r) {
                                    if (r != null) _changeRole(m.id, r);
                                  },
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.remove_circle_outline,
                                    color: p.danger,
                                  ),
                                  onPressed: () => _removeMember(m.id),
                                ),
                              ],
                            )
                          : null,
                    );
                  }),
                  if (available.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                      child: Text(
                        'Add from contacts',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: p.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    ...available.map(
                      (c) => ListTile(
                        leading: AppAvatar(
                          name: c.name,
                          size: 38,
                          isOnline: c.isOnline,
                        ),
                        title: Text(c.name),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: AppColors.lavenderDark,
                          ),
                          onPressed: () => _addMember(c.id, c.name),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── EXPORT SHEET ────────────────────────────────────────────────────────────

void showCanvasExportSheet(
  BuildContext context,
  CanvasBoard board,
  GlobalKey<DrawingCanvasState> canvasKey,
) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ExportSheet(board: board, canvasKey: canvasKey),
  );
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.board, required this.canvasKey});
  final CanvasBoard board;
  final GlobalKey<DrawingCanvasState> canvasKey;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  bool _busy = false;

  Future<Uint8List?> _capturePng() async {
    return widget.canvasKey.currentState?.exportImage(pixelRatio: 2.0);
  }

  Future<Uint8List> _buildPdf(Uint8List pngBytes) async {
    final doc = pw.Document();
    final image = pw.MemoryImage(pngBytes);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (_) => pw.Center(
          child: pw.Image(image, fit: pw.BoxFit.contain),
        ),
      ),
    );
    return doc.save();
  }

  Future<void> _export({required bool isPdf, required bool share}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final png = await _capturePng();
      if (png == null) {
        if (mounted) {
          AppSnackBar.show(context, 'Nothing to export yet', isError: true);
        }
        return;
      }
      final bytes = isPdf ? await _buildPdf(png) : png;
      final ext = isPdf ? 'pdf' : 'png';
      final path = await MediaStorage.newPath(ext);
      await File(path).writeAsBytes(bytes);

      if (share) {
        sl<AppLockCubit>().ignoreNextResume();
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(path)],
            text: widget.board.title,
          ),
        );
        if (mounted) Navigator.pop(context);
      } else {
        if (mounted) {
          Navigator.pop(context);
          AppSnackBar.show(
            context,
            'Saved ${ext.toUpperCase()} to app documents',
          );
        }
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(context, 'Export failed', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Export canvas',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              )
            else ...[
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Save as PNG'),
                subtitle: const Text('High-resolution image'),
                onTap: () => _export(isPdf: false, share: false),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Save as PDF'),
                subtitle: const Text('Single page fit to content'),
                onTap: () => _export(isPdf: true, share: false),
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('Share PNG'),
                onTap: () => _export(isPdf: false, share: true),
              ),
              ListTile(
                leading: const Icon(Icons.ios_share_rounded),
                title: const Text('Share PDF'),
                onTap: () => _export(isPdf: true, share: true),
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ─── MINI CHAT PANEL ─────────────────────────────────────────────────────────

void showCanvasChatSheet(
  BuildContext context,
  String boardId,
  CanvasRepository repo,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: _CanvasChatSheet(boardId: boardId, repo: repo),
    ),
  );
}

class _CanvasChatSheet extends StatefulWidget {
  const _CanvasChatSheet({required this.boardId, required this.repo});
  final String boardId;
  final CanvasRepository repo;

  @override
  State<_CanvasChatSheet> createState() => _CanvasChatSheetState();
}

class _CanvasChatSheetState extends State<_CanvasChatSheet> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<MessageEntity> _messages = [];
  bool _loading = true;
  bool _recording = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final res = await widget.repo.getCanvasChat(widget.boardId);
    if (!mounted) return;
    res.fold(
      (_) => setState(() => _loading = false),
      (list) => setState(() {
        _messages = list;
        _loading = false;
      }),
    );
  }

  Future<void> _send(MessageEntity msg) async {
    final res = await widget.repo.sendCanvasChat(widget.boardId, msg);
    if (!mounted) return;
    res.fold(
      (f) => AppSnackBar.show(context, f.message, isError: true),
      (saved) {
        setState(() => _messages = [..._messages, saved]);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollCtrl.hasClients) {
            _scrollCtrl.animateTo(
              _scrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            );
          }
        });
      },
    );
  }

  void _sendText() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    _send(
      MessageEntity(
        id: 'cc_${DateTime.now().microsecondsSinceEpoch}',
        conversationId: widget.boardId,
        text: text,
        isMe: true,
        time: DateTime.now(),
        senderName: 'You',
      ),
    );
  }

  Future<void> _pickAttachment() async {
    final kind = await showAttachSheet(context);
    if (kind == null || kind == AttachKind.canvas) return;
    final data = await AttachmentPicker.pick(kind);
    if (data == null) return;
    await _send(
      MessageEntity(
        id: 'cc_${DateTime.now().microsecondsSinceEpoch}',
        conversationId: widget.boardId,
        text: '',
        isMe: true,
        time: DateTime.now(),
        senderName: 'You',
        type: data.type,
        mediaPath: data.path,
        fileName: data.fileName,
        fileSize: data.fileSize,
        durationMs: data.durationMs,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Canvas chat',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _messages.isEmpty
                      ? const EmptyState(
                          icon: Icons.forum_outlined,
                          title: 'No canvas messages yet',
                          message: 'Discuss ideas right beside the board.',
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          itemCount: _messages.length,
                          itemBuilder: (_, i) {
                            final m = _messages[i];
                            return MessageBubble(
                              text: m.text,
                              time: m.time,
                              isMe: m.isMe,
                              senderName: m.isMe ? null : m.senderName,
                              attachment: m.hasAttachment
                                  ? MessageAttachmentView(message: m)
                                  : null,
                            );
                          },
                        ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: _recording
                    ? VoiceRecorderBar(
                        onCancel: () => setState(() => _recording = false),
                        onSend: (path, durationMs) {
                          setState(() => _recording = false);
                          _send(
                            MessageEntity(
                              id: 'cc_${DateTime.now().microsecondsSinceEpoch}',
                              conversationId: widget.boardId,
                              text: '',
                              isMe: true,
                              time: DateTime.now(),
                              senderName: 'You',
                              type: MessageType.voice,
                              mediaPath: path,
                              durationMs: durationMs,
                            ),
                          );
                        },
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.surfaceAlt,
                          borderRadius: BorderRadius.circular(32),
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => setState(() => _recording = true),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.lavenderLight,
                                ),
                                child: const Icon(
                                  Icons.mic_none_rounded,
                                  color: AppColors.lavenderDark,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  hintText: 'Message canvas...',
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                                onSubmitted: (_) => _sendText(),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.attach_file_rounded),
                              onPressed: _pickAttachment,
                            ),
                            GestureDetector(
                              onTap: _sendText,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.lavender,
                                ),
                                child: const Icon(
                                  Icons.send_rounded,
                                  color: AppColors.ink,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
