import 'dart:io';

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_canvas.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_controller.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

/// Full-screen doodle composer for Doodle reactions and standalone Doodles.
/// Returns the saved PNG file path or null if cancelled.
Future<String?> showDoodleSheet(
  BuildContext context, {
  MessageEntity? replyContext,
  String title = 'Doodle',
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DoodleSheet(replyContext: replyContext, title: title),
  );
}

class _DoodleSheet extends StatefulWidget {
  const _DoodleSheet({this.replyContext, required this.title});
  final MessageEntity? replyContext;
  final String title;

  @override
  State<_DoodleSheet> createState() => _DoodleSheetState();
}

class _DoodleSheetState extends State<_DoodleSheet> {
  final _canvasKey = GlobalKey<DrawingCanvasState>();
  final _ctrl = DrawingController(initialWidth: 5);
  bool _saving = false;

  static const _colors = [
    AppColors.ink,
    AppColors.lavenderDark,
    AppColors.tanDark,
    AppColors.error,
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_ctrl.items.isEmpty) {
      AppSnackBar.show(context, 'Draw something first', isError: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final png = await _canvasKey.currentState?.exportImage(pixelRatio: 2.0);
      if (png == null) return;
      final path = await MediaStorage.newPath('png');
      await File(path).writeAsBytes(png);
      if (mounted) Navigator.pop(context, path);
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(context, 'Could not save doodle', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Text(
                  widget.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                ListenableBuilder(
                  listenable: _ctrl,
                  builder: (_, __) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Undo',
                        icon: const Icon(Icons.undo_rounded),
                        onPressed: _ctrl.canUndo ? _ctrl.undo : null,
                      ),
                      IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: _ctrl.items.isNotEmpty ? _ctrl.clear : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                FilledButton(
                  onPressed: _saving ? null : _send,
                  child: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Send'),
                ),
              ],
            ),
          ),
          if (widget.replyContext != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                widget.replyContext!.previewText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.textSecondary, fontSize: 13),
              ),
            ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: DrawingCanvas(
                key: _canvasKey,
                controller: _ctrl,
                backgroundColor: AppColors.surface,
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: ListenableBuilder(
                listenable: _ctrl,
                builder: (_, __) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final c in _colors)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: GestureDetector(
                          onTap: () => _ctrl.setColor(c),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c,
                              border: Border.all(
                                color: _ctrl.color.toARGB32() == c.toARGB32()
                                    ? AppColors.lavender
                                    : p.border,
                                width: _ctrl.color.toARGB32() == c.toARGB32()
                                    ? 3
                                    : 1,
                              ),
                            ),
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
    );
  }
}
