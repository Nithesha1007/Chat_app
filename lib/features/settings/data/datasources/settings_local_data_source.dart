import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SettingsLocalDataSource {
  Future<SettingsEntity> getSettings();
  Future<void> saveSettings(SettingsEntity settings);
}

class SettingsLocalDataSourceImpl implements SettingsLocalDataSource {
  SettingsLocalDataSourceImpl(this._prefs);
  final SharedPreferences _prefs;

  @override
  Future<SettingsEntity> getSettings() async => SettingsEntity(
        fontScale: _prefs.getDouble('set_font_scale') ?? 1.0,
        wallpaperIndex: _prefs.getInt('set_wallpaper') ?? 0,
        themeMode: _prefs.getString('set_theme_mode') ?? 'system',
        bubbleColorIndex: _prefs.getInt('set_bubble_color') ?? 0,
        notificationSound: _prefs.getBool('set_notif_sound') ?? true,
        notificationSoundPath: _prefs.getString('set_notif_sound_path'),
        messagePreview: _prefs.getBool('set_msg_preview') ?? true,
        hideLastSeen: _prefs.getBool('set_hide_last_seen') ?? false,
        profileVisible: _prefs.getBool('set_profile_visible') ?? true,
        readReceipts: _prefs.getBool('set_read_receipts') ?? true,
        autoDownloadPhotos: _prefs.getString('set_auto_dl_photos') ?? 'wifi',
        autoDownloadVideos: _prefs.getString('set_auto_dl_videos') ?? 'wifi',
        autoDownloadDocuments: _prefs.getString('set_auto_dl_docs') ?? 'wifi',
        autoDownloadVoice: _prefs.getString('set_auto_dl_voice') ?? 'wifi',
        appLockEnabled: _prefs.getBool('set_app_lock') ?? false,
        appLockTimeoutSeconds: _prefs.getInt('set_app_lock_timeout') ?? 0,
        smartRepliesEnabled: _prefs.getBool('set_smart_replies') ?? true,
      );

  @override
  Future<void> saveSettings(SettingsEntity s) async {
    await _prefs.setDouble('set_font_scale', s.fontScale);
    await _prefs.setInt('set_wallpaper', s.wallpaperIndex);
    await _prefs.setString('set_theme_mode', s.themeMode);
    await _prefs.setInt('set_bubble_color', s.bubbleColorIndex);
    await _prefs.setBool('set_notif_sound', s.notificationSound);
    if (s.notificationSoundPath == null) {
      await _prefs.remove('set_notif_sound_path');
    } else {
      await _prefs.setString('set_notif_sound_path', s.notificationSoundPath!);
    }
    await _prefs.setBool('set_msg_preview', s.messagePreview);
    await _prefs.setBool('set_hide_last_seen', s.hideLastSeen);
    await _prefs.setBool('set_profile_visible', s.profileVisible);
    await _prefs.setBool('set_read_receipts', s.readReceipts);
    await _prefs.setString('set_auto_dl_photos', s.autoDownloadPhotos);
    await _prefs.setString('set_auto_dl_videos', s.autoDownloadVideos);
    await _prefs.setString('set_auto_dl_docs', s.autoDownloadDocuments);
    await _prefs.setString('set_auto_dl_voice', s.autoDownloadVoice);
    await _prefs.setBool('set_app_lock', s.appLockEnabled);
    await _prefs.setInt('set_app_lock_timeout', s.appLockTimeoutSeconds);
    await _prefs.setBool('set_smart_replies', s.smartRepliesEnabled);
  }
}
