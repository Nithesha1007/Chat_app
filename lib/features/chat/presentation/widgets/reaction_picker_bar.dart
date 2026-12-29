import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/chat/data/datasources/reaction_prefs_store.dart';
import 'package:namma_chat/features/chat/domain/entities/reaction_catalog.dart';
import 'package:namma_chat/injection_container.dart';

/// Floating reaction picker with Quick | Animated | Stickers | Favourites tabs.
class ReactionPickerBar extends StatefulWidget {
  const ReactionPickerBar({
    super.key,
    required this.myReaction,
    required this.onSelect,
  });

  final String? myReaction;
  final ValueChanged<String> onSelect;

  @override
  State<ReactionPickerBar> createState() => _ReactionPickerBarState();
}

class _ReactionPickerBarState extends State<ReactionPickerBar> {
  final _store = sl<ReactionPrefsStore>();
  int _tab = 0; // 0: Quick, 1: Animated, 2: Stickers, 3: Favourites
  late List<String> _favs = _store.getFavourites();
  late List<String> _stickers = _store.getStickers();

  Future<void> _toggleFav(String emoji) async {
    HapticFeedback.selectionClick();
    final next = await _store.toggleFavourite(emoji);
    if (!mounted) return;
    setState(() => _favs = next);
    AppSnackBar.show(
      context,
      next.contains(emoji)
          ? 'Added $emoji to Favourites'
          : 'Removed $emoji from Favourites',
    );
  }

  Future<void> _addSticker() async {
    final path = await _store.pickAndAddSticker();
    if (path != null && mounted) {
      setState(() => _stickers = _store.getStickers());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const tabs = ['Quick', 'Animated', 'Stickers', 'Favourites'];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: List.generate(tabs.length, (i) {
              final selected = _tab == i;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(tabs[i], style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  onSelected: (_) => setState(() => _tab = i),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 54,
          child: _tab == 2
              ? ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    GestureDetector(
                      onTap: _addSticker,
                      child: Container(
                        width: 48,
                        height: 48,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: p.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: p.border),
                        ),
                        child: const Icon(Icons.add_photo_alternate_outlined,
                            color: AppColors.lavenderDark),
                      ),
                    ),
                    for (final path in _stickers)
                      GestureDetector(
                        onTap: () => widget.onSelect('sticker:$path'),
                        child: Container(
                          width: 48,
                          height: 48,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: widget.myReaction == 'sticker:$path'
                                  ? AppColors.lavenderDark
                                  : p.border,
                              width:
                                  widget.myReaction == 'sticker:$path' ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.file(File(path), fit: BoxFit.cover),
                        ),
                      ),
                  ],
                )
              : ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: _itemsForTab().map((e) {
                    final selected = widget.myReaction == e;
                    return GestureDetector(
                      onTap: () => widget.onSelect(e),
                      onLongPress: () => _toggleFav(e),
                      child: Container(
                        width: 48,
                        height: 48,
                        margin: const EdgeInsets.only(right: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected
                              ? AppColors.lavenderLight
                              : Colors.transparent,
                        ),
                        child: Text(e, style: const TextStyle(fontSize: 28)),
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  List<String> _itemsForTab() {
    switch (_tab) {
      case 1:
        return ReactionCatalog.animated.map((e) => e.glyph).toList();
      case 3:
        return _favs;
      default:
        return ReactionCatalog.quick.map((e) => e.glyph).toList();
    }
  }
}
