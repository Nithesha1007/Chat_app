import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/theme/canvas_colors.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/app_text_field.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_templates.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_list_bloc.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/spaces/presentation/widgets/spaces_widgets.dart';
import 'package:namma_chat/injection_container.dart';

class CanvasHomeView extends StatefulWidget {
  const CanvasHomeView({super.key});

  @override
  State<CanvasHomeView> createState() => _CanvasHomeViewState();
}

class _CanvasHomeViewState extends State<CanvasHomeView> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  int _filterIdx = 0; // 0 All, 1 Mine, 2 Shared with me, 3 Pinned, 4 Mind maps

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final templates =
        CanvasTemplates.all.where((t) => t.id != 'blank').toList();

    return BlocListener<CanvasListBloc, CanvasListState>(
      listenWhen: (prev, curr) =>
          curr.createdBoardId != null &&
          prev.createdBoardId != curr.createdBoardId,
      listener: (context, state) {
        context.push('/canvas/${state.createdBoardId!}');
      },
      child: BlocBuilder<CanvasListBloc, CanvasListState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator.adaptive());
          }

          final filtered = state.boards.where((b) {
            if (_query.isNotEmpty &&
                !b.title.toLowerCase().contains(_query.toLowerCase())) {
              return false;
            }
            switch (_filterIdx) {
              case 1:
                return b.ownerId == 'me';
              case 2:
                return b.ownerId != 'me';
              case 3:
                return b.pinned;
              case 4:
                return b.nodes.isNotEmpty || b.templateId == 'brainstorm';
              default:
                return true;
            }
          }).toList();

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              context.isCompact ? 176 : 96,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: SpacesSearchBar(
                      controller: _searchCtrl,
                      hint: 'Search boards...',
                      onChanged: (v) => setState(() => _query = v.trim()),
                      onClear: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Templates',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => context.push('/canvas/templates'),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.lavenderLight.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_mosaic_outlined,
                          color: AppColors.lavenderDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilterChipsRow(
                labels: const [
                  'All',
                  'Mine',
                  'Shared with me',
                  'Pinned',
                  'Mind maps',
                ],
                selectedIndex: _filterIdx,
                onSelected: (i) => setState(() => _filterIdx = i),
              ),
              const SizedBox(height: 14),
              SectionHeader(
                title: 'Start from a template',
                actionLabel: 'See all',
                onAction: () => context.push('/canvas/templates'),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: templates.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final t = templates[i];
                    return GestureDetector(
                      onTap: () =>
                          showCreateCanvasSheet(context, initialTemplateId: t.id),
                      child: Container(
                        width: 150,
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.tan.withValues(alpha: 0.45),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _TemplateMiniPainter(t.id),
                              ),
                            ),
                            Align(
                              alignment: Alignment.bottomLeft,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  6,
                                  10,
                                  8,
                                ),
                                color: p.surface.withValues(alpha: 0.9),
                                child: Text(
                                  t.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'Recent boards'),
              const SizedBox(height: 8),
              if (state.boards.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(
                    children: [
                      const EmptyState(
                        icon: Icons.draw_outlined,
                        title: 'No boards yet',
                        message: 'Create your first collaborative canvas.',
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Create your first canvas',
                        onPressed: () => showCreateCanvasSheet(context),
                      ),
                    ],
                  ),
                )
              else if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matching boards',
                    message: 'Try a different search or filter.',
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: context.isCompact ? 2 : 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
                  itemBuilder: (_, i) => _BoardCard(board: filtered[i]),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _BoardCard extends StatefulWidget {
  const _BoardCard({required this.board});
  final CanvasBoard board;

  @override
  State<_BoardCard> createState() => _BoardCardState();
}

class _BoardCardState extends State<_BoardCard> {
  bool _pressed = false;

  String _relativeEdited(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Edited just now';
    if (diff.inMinutes < 60) return 'Edited ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Edited ${diff.inHours}h ago';
    return 'Edited ${diff.inDays}d ago';
  }

  Future<void> _showActions(BuildContext context) async {
    final bloc = context.read<CanvasListBloc>();
    final board = widget.board;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(board.pinned
                  ? Icons.push_pin_rounded
                  : Icons.push_pin_outlined),
              title: Text(board.pinned ? 'Unpin' : 'Pin'),
              onTap: () {
                Navigator.pop(ctx);
                bloc.add(CanvasBoardPinToggled(board));
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename'),
              onTap: () async {
                Navigator.pop(ctx);
                final ctrl = TextEditingController(text: board.title);
                final next = await showDialog<String>(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    title: const Text('Rename canvas'),
                    content: TextField(controller: ctrl, autofocus: true),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dCtx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dCtx, ctrl.text.trim()),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
                ctrl.dispose();
                if (next != null && next.isNotEmpty) {
                  bloc.add(CanvasBoardRenamed(board.id, next));
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Duplicate'),
              onTap: () {
                Navigator.pop(ctx);
                bloc.add(CanvasBoardDuplicated(board.id));
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share to chat'),
              onTap: () {
                Navigator.pop(ctx);
                showShareCanvasToChat(context, board);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded,
                  color: context.palette.danger),
              title: Text('Delete',
                  style: TextStyle(color: context.palette.danger)),
              onTap: () {
                Navigator.pop(ctx);
                bloc.add(CanvasBoardDeleted(board.id));
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final palette = context.palette;
    final thumb = board.thumbnailPath;
    final hasThumb =
        thumb != null && !kIsWeb && File(thumb).existsSync();
    final isBlank = board.items.isEmpty &&
        board.notes.isEmpty &&
        board.nodes.isEmpty &&
        board.comments.isEmpty;
    final friendCount = board.members.length - 1;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () => context.push('/canvas/${board.id}'),
      onLongPress: () => _showActions(context),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: _pressed ? 0.97 : 1,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.tan.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: palette.surfaceAlt.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: hasThumb
                            ? Image.file(File(thumb), fit: BoxFit.cover)
                            : isBlank
                                ? CustomPaint(
                                    painter: _BlankBoardPainter(),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.edit_outlined,
                                            size: 22,
                                            color: AppColors.inkSoft
                                                .withValues(alpha: 0.5),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Blank board',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.inkSoft
                                                  .withValues(alpha: 0.7),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : CustomPaint(
                                    painter: _BoardMiniPreviewPainter(board),
                                  ),
                      ),
                      if (board.pinned)
                        Positioned(
                          left: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.push_pin_rounded,
                              size: 12,
                              color: AppColors.lavenderDark,
                            ),
                          ),
                        ),
                      if (friendCount > 0)
                        Positioned(
                          right: 6,
                          top: 6,
                          child: OnlineBadge(count: friendCount),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      board.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showActions(context),
                    child: Icon(
                      Icons.more_horiz_rounded,
                      size: 18,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  AvatarStack(
                    names: board.members.map((m) => m.name).toList(),
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _relativeEdited(board.updatedAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlankBoardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppColors.tan.withValues(alpha: 0.35);
    for (double x = 10; x < size.width; x += 14) {
      for (double y = 10; y < size.height; y += 14) {
        canvas.drawCircle(Offset(x, y), 1.1, p);
      }
    }
  }

  @override
  bool shouldRepaint(_BlankBoardPainter old) => false;
}

class _BoardMiniPreviewPainter extends CustomPainter {
  const _BoardMiniPreviewPainter(this.board);
  final CanvasBoard board;

  @override
  void paint(Canvas canvas, Size size) {
    _BlankBoardPainter().paint(canvas, size);
    final sx = size.width / 1200;
    final sy = size.height / 900;

    for (final n in board.notes) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          (n.x * sx).clamp(6.0, size.width - 28),
          (n.y * sy).clamp(6.0, size.height - 22),
          24,
          18,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = CanvasColors.stickyAt(n.colorIndex),
      );
    }

    for (final node in board.nodes) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(
              (node.x * sx).clamp(16.0, size.width - 16),
              (node.y * sy).clamp(12.0, size.height - 12),
            ),
            width: 26,
            height: 12,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = AppColors.lavenderDark,
      );
    }

    for (final item in board.items) {
      if (item is StrokeItem && item.points.length > 1) {
        final path = Path()
          ..moveTo(item.points.first.dx * sx, item.points.first.dy * sy);
        for (final pt in item.points.skip(1)) {
          path.lineTo(pt.dx * sx, pt.dy * sy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = Color(item.color)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BoardMiniPreviewPainter old) => old.board != board;
}

class _TemplateMiniPainter extends CustomPainter {
  const _TemplateMiniPainter(this.templateId);
  final String templateId;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.lavenderLight.withValues(alpha: 0.45),
    );
    switch (templateId) {
      case 'trip':
        final p = Paint()
          ..color = AppColors.lavenderDark
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke;
        final path = Path()
          ..moveTo(20, 56)
          ..quadraticBezierTo(65, 16, 125, 44);
        canvas.drawPath(path, p);
        canvas.drawCircle(
            const Offset(20, 56), 5, Paint()..color = AppColors.tanDark);
        canvas.drawCircle(
            const Offset(125, 44), 5, Paint()..color = AppColors.lavenderDark);
      case 'study':
        for (int i = 0; i < 3; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(20, 14 + i * 16.0, 110, 10),
              const Radius.circular(4),
            ),
            Paint()..color = AppColors.creamDark,
          );
        }
      case 'brainstorm':
        canvas.drawCircle(
            const Offset(75, 36), 12, Paint()..color = AppColors.lavenderDark);
        for (final o in const [
          Offset(32, 22),
          Offset(118, 22),
          Offset(36, 54),
          Offset(114, 54),
        ]) {
          canvas.drawLine(
            const Offset(75, 36),
            o,
            Paint()..color = AppColors.lavender,
          );
          canvas.drawCircle(o, 6, Paint()..color = AppColors.tanDark);
        }
      case 'birthday':
        for (final b in const [
          (Offset(45, 34), AppColors.lavenderDark),
          (Offset(75, 26), AppColors.lavender),
          (Offset(105, 36), AppColors.tanDark),
        ]) {
          canvas.drawCircle(b.$1, 10, Paint()..color = b.$2);
        }
      default:
        for (int i = 0; i < 3; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(16 + i * 42.0, 14, 34, 48),
              const Radius.circular(6),
            ),
            Paint()..color = AppColors.creamDark,
          );
        }
    }
  }

  @override
  bool shouldRepaint(_TemplateMiniPainter old) => old.templateId != templateId;
}

Future<void> showCreateCanvasSheet(
  BuildContext context, {
  String initialTemplateId = 'blank',
}) async {
  final bloc = context.read<CanvasListBloc>();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => _CreateCanvasForm(
      initialTemplateId: initialTemplateId,
      onCreate: (title, templateId, members) {
        Navigator.pop(ctx);
        bloc.add(CanvasBoardCreated(
          title: title,
          templateId: templateId,
          members: members,
        ));
      },
    ),
  );
}

class _CreateCanvasForm extends StatefulWidget {
  const _CreateCanvasForm({
    required this.initialTemplateId,
    required this.onCreate,
  });

  final String initialTemplateId;
  final void Function(
    String title,
    String templateId,
    List<CanvasMember> members,
  ) onCreate;

  @override
  State<_CreateCanvasForm> createState() => _CreateCanvasFormState();
}

class _CreateCanvasFormState extends State<_CreateCanvasForm> {
  final _title = TextEditingController();
  late String _templateId = widget.initialTemplateId;
  final Set<String> _selectedIds = {};

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contacts = context.watch<ContactsBloc>().state.contacts;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'New canvas',
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _title,
            label: 'Canvas title',
            hint: 'Weekend trip plan',
            icon: Icons.draw_outlined,
          ),
          const SizedBox(height: 14),
          Text('Template',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in CanvasTemplates.all)
                ChoiceChip(
                  label: Text(t.title),
                  selected: _templateId == t.id,
                  onSelected: (_) => setState(() => _templateId = t.id),
                ),
            ],
          ),
          if (contacts.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Members',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: contacts.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = contacts[i];
                  final picked = _selectedIds.contains(c.id);
                  return FilterChip(
                    label: Text(c.name.split(' ').first),
                    selected: picked,
                    onSelected: (v) => setState(() {
                      v ? _selectedIds.add(c.id) : _selectedIds.remove(c.id);
                    }),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 18),
          AppButton(
            label: 'Create',
            onPressed: () {
              final members = [
                for (final c in contacts)
                  if (_selectedIds.contains(c.id))
                    CanvasMember(id: c.id, name: c.name),
              ];
              widget.onCreate(_title.text, _templateId, members);
            },
          ),
        ],
      ),
    );
  }
}

Future<void> showShareCanvasToChat(
  BuildContext context,
  CanvasBoard board,
) async {
  final chats = context.read<ChatListBloc>().state.conversations;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'Share canvas to...',
                style: Theme.of(ctx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: chats.length,
                itemBuilder: (_, i) {
                  final c = chats[i];
                  return ListTile(
                    leading: AppAvatar(name: c.name, size: 40),
                    title: Text(c.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await sl<SendMessage>()(SendMessageParams(
                        conversationId: c.id,
                        text: board.title,
                        attachment: AttachmentData(
                          type: MessageType.canvas,
                          path: board.thumbnailPath ?? '',
                          fileName: board.id,
                        ),
                      ));
                      if (context.mounted) {
                        context
                            .read<ChatListBloc>()
                            .add(const ChatListRefreshed());
                        AppSnackBar.show(context, 'Shared to ${c.name}');
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
