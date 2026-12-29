import 'package:flutter/material.dart';
import 'package:namma_chat/core/config/feature_flags.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';

enum AttachKind {
  cameraPhoto,
  cameraVideo,
  galleryPhoto,
  galleryVideo,
  document,
  canvas,
  poll,
  doodle,
  puzzle,
}

/// Paperclip button -> choose what to send.
Future<AttachKind?> showAttachSheet(BuildContext context) {
  const options = [
    (AttachKind.cameraPhoto, Icons.photo_camera_rounded, 'Camera'),
    (AttachKind.galleryPhoto, Icons.photo_library_rounded, 'Photo'),
    (AttachKind.cameraVideo, Icons.videocam_rounded, 'Record video'),
    (AttachKind.galleryVideo, Icons.video_library_rounded, 'Video'),
    (AttachKind.document, Icons.insert_drive_file_rounded, 'Document'),
  ];

  final collab = <(IconData, String)>[
    if (FeatureFlags.canvas) (Icons.draw_outlined, 'Canvas'),
    if (FeatureFlags.puzzles) (Icons.extension_outlined, 'Puzzle'),
    if (FeatureFlags.polls) (Icons.poll_outlined, 'Poll'),
    if (FeatureFlags.doodles) (Icons.gesture_rounded, 'Doodle'),
  ];

  final palette = context.palette;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<AttachKind>(
    context: context,
    showDragHandle: true,
    backgroundColor: palette.surface,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 22,
              runSpacing: 18,
              children: [
                for (final o in options)
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.pop(sheetContext, o.$1),
                    child: SizedBox(
                      width: 84,
                      child: Column(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? palette.surfaceAlt
                                  : AppColors.lavenderLight,
                            ),
                            child: Icon(o.$2,
                                color: AppColors.lavenderDark, size: 28),
                          ),
                          const SizedBox(height: 8),
                          Text(o.$3,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.labelMedium),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (collab.isNotEmpty) ...[
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Create with friends',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 22,
                runSpacing: 18,
                children: [
                  for (final c in collab)
                    InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pop(
                        sheetContext,
                        switch (c.$2) {
                          'Canvas' => AttachKind.canvas,
                          'Poll' => AttachKind.poll,
                          'Doodle' => AttachKind.doodle,
                          'Puzzle' => AttachKind.puzzle,
                          _ => null,
                        },
                      ),
                      child: SizedBox(
                        width: 84,
                        child: Column(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark
                                    ? palette.surfaceAlt
                                    : AppColors.creamDark,
                              ),
                              child: Icon(c.$1,
                                  color: AppColors.lavenderDark, size: 28),
                            ),
                            const SizedBox(height: 8),
                            Text(c.$2,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelMedium),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
