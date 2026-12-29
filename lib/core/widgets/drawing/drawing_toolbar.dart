import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/theme/canvas_colors.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_controller.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';

class DrawingToolbar extends StatelessWidget {
  const DrawingToolbar({
    super.key,
    required this.controller,
    this.showShapes = true,
  });

  final DrawingController controller;
  final bool showShapes;

  Future<void> _showSizePopover(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Stroke size'),
        content: AnimatedBuilder(
          animation: controller,
          builder: (_, __) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: controller.width * 1.5,
                height: controller.width * 1.5,
                decoration: BoxDecoration(
                  color: controller.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 12),
              Slider.adaptive(
                value: controller.width,
                min: 1.5,
                max: 24.0,
                activeColor: AppColors.lavenderDark,
                onChanged: controller.setWidth,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.tool;
        final isShape = t == DrawingTool.line ||
            t == DrawingTool.arrow ||
            t == DrawingTool.rect ||
            t == DrawingTool.ellipse;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: palette.border.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.14),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ToolBtn(
                  icon: Icons.edit_rounded,
                  tooltip: 'Pen',
                  selected: t == DrawingTool.pen,
                  onTap: () => controller.setTool(DrawingTool.pen),
                ),
                _ToolBtn(
                  icon: Icons.create_outlined,
                  tooltip: 'Pencil',
                  selected: t == DrawingTool.pencil,
                  onTap: () => controller.setTool(DrawingTool.pencil),
                ),
                _ToolBtn(
                  icon: Icons.brush_rounded,
                  tooltip: 'Marker',
                  selected: t == DrawingTool.marker,
                  onTap: () => controller.setTool(DrawingTool.marker),
                ),
                _ToolBtn(
                  icon: Icons.auto_fix_normal_rounded,
                  tooltip: 'Eraser',
                  selected: t == DrawingTool.eraser,
                  onTap: () => controller.setTool(DrawingTool.eraser),
                ),
                if (showShapes)
                  PopupMenuButton<DrawingTool>(
                    tooltip: 'Shapes',
                    onSelected: controller.setTool,
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: DrawingTool.line,
                        child: Text('Line'),
                      ),
                      PopupMenuItem(
                        value: DrawingTool.arrow,
                        child: Text('Arrow'),
                      ),
                      PopupMenuItem(
                        value: DrawingTool.rect,
                        child: Text('Rectangle'),
                      ),
                      PopupMenuItem(
                        value: DrawingTool.ellipse,
                        child: Text('Ellipse'),
                      ),
                    ],
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isShape ? AppColors.lavenderLight : null,
                      ),
                      child: Icon(
                        Icons.category_outlined,
                        size: 20,
                        color: isShape
                            ? AppColors.lavenderDark
                            : palette.textPrimary,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Container(
                  width: 1,
                  height: 22,
                  color: palette.border.withValues(alpha: 0.4),
                ),
                const SizedBox(width: 6),
                for (final c in CanvasColors.inkColors)
                  GestureDetector(
                    onTap: () => controller.setColor(c),
                    child: Container(
                      width: 22,
                      height: 22,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: controller.color.toARGB32() == c.toARGB32()
                              ? AppColors.lavenderDark
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Stroke size',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showSizePopover(context),
                  icon: Container(
                    width: (controller.width * 0.8 + 6).clamp(8, 22),
                    height: (controller.width * 0.8 + 6).clamp(8, 22),
                    decoration: BoxDecoration(
                      color: controller.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Undo',
                  visualDensity: VisualDensity.compact,
                  onPressed: controller.canUndo ? controller.undo : null,
                  icon: const Icon(Icons.undo_rounded, size: 20),
                ),
                IconButton(
                  tooltip: 'Redo',
                  visualDensity: VisualDensity.compact,
                  onPressed: controller.canRedo ? controller.redo : null,
                  icon: const Icon(Icons.redo_rounded, size: 20),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ToolBtn extends StatelessWidget {
  const _ToolBtn({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? AppColors.lavenderLight : null,
          ),
          child: Icon(
            icon,
            size: 20,
            color:
                selected ? AppColors.lavenderDark : context.palette.textPrimary,
          ),
        ),
      ),
    );
  }
}
