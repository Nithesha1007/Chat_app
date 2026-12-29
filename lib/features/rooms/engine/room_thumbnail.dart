import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/engine/iso_projection.dart';
import 'package:namma_chat/features/rooms/engine/room_iso_painter.dart';
import 'package:namma_chat/features/rooms/presentation/rooms_palette.dart';

/// Renders the real isometric room once to a cached ui.Image keyed by room id + version.
/// Never repaints per frame inside lists.
class RoomThumbnail extends StatefulWidget {
  const RoomThumbnail({
    super.key,
    required this.room,
    this.width = 300,
    this.height = 150,
  });

  final RoomEntity room;
  final double width;
  final double height;

  @override
  State<RoomThumbnail> createState() => _RoomThumbnailState();
}

class _RoomThumbnailState extends State<RoomThumbnail> {
  static final Map<String, ui.Image> _cache = {};

  ui.Image? _image;
  bool _failed = false;

  String get _cacheKey =>
      '${widget.room.id}_${widget.room.type.name}_${widget.room.themeIndex}_${widget.room.lighting.name}_${widget.room.furniture.length}_${widget.width.round()}x${widget.height.round()}';

  @override
  void initState() {
    super.initState();
    _ensureImage();
  }

  @override
  void didUpdateWidget(RoomThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room != widget.room ||
        oldWidget.width != widget.width ||
        oldWidget.height != widget.height) {
      _ensureImage();
    }
  }

  Future<void> _ensureImage() async {
    final key = _cacheKey;
    final cached = _cache[key];
    if (cached != null) {
      if (mounted) setState(() => _image = cached);
      return;
    }

    try {
      final w = widget.width.isFinite && widget.width > 0 ? widget.width : 300.0;
      final h =
          widget.height.isFinite && widget.height > 0 ? widget.height : 150.0;
      final size = Size(w, h);
      final proj = IsoProjection.fit(
        size: size,
        rows: widget.room.gridRows,
        cols: widget.room.gridCols,
        paddingFactor: 0.90,
      );
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder, Offset.zero & size);
      paintIsoRoomStatic(canvas, size, widget.room, proj);
      for (final f in widget.room.furniture) {
        drawIsoFurniture(canvas, proj, f);
      }
      final pic = recorder.endRecording();
      final img = await pic.toImage(
        w.round().clamp(1, 800),
        h.round().clamp(1, 600),
      );
      pic.dispose();
      _cache[key] = img;
      if (mounted) {
        setState(() {
          _image = img;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_image != null) {
      return RawImage(
        image: _image,
        width: widget.width,
        height: widget.height,
        fit: BoxFit.cover,
      );
    }
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [RoomsPalette.cardDarkTop, RoomsPalette.cardDarkBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: _failed
          ? Icon(
              Icons.meeting_room_outlined,
              color: AppColors.lavender.withValues(alpha: 0.5),
            )
          : null,
    );
  }
}
