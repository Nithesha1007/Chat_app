import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores custom reaction stickers ('reaction_stickers_v1') and
/// favourite reaction emojis ('reaction_favs_v1').
class ReactionPrefsStore {
  ReactionPrefsStore(this._prefs);
  final SharedPreferences _prefs;

  static const _favsKey = 'reaction_favs_v1';
  static const _stickersKey = 'reaction_stickers_v1';

  List<String> getFavourites() {
    final raw = _prefs.getString(_favsKey);
    if (raw == null) return ['❤️', '🔥', '😂', '👍'];
    return List<String>.from(jsonDecode(raw) as List);
  }

  Future<List<String>> toggleFavourite(String emoji) async {
    final list = getFavourites();
    if (list.contains(emoji)) {
      list.remove(emoji);
    } else {
      list.insert(0, emoji);
      if (list.length > 16) list.removeLast();
    }
    await _prefs.setString(_favsKey, jsonEncode(list));
    return list;
  }

  List<String> getStickers() {
    final raw = _prefs.getString(_stickersKey);
    if (raw == null) return const [];
    final list = List<String>.from(jsonDecode(raw) as List);
    return list.where((p) => File(p).existsSync()).toList();
  }

  Future<String?> pickAndAddSticker() async {
    sl<AppLockCubit>().ignoreNextResume();
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final saved = await MediaStorage.saveCopy(picked.path);
    final list = [...getStickers(), saved];
    await _prefs.setString(_stickersKey, jsonEncode(list));
    return saved;
  }
}
