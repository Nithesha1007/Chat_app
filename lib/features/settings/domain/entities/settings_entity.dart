import 'package:equatable/equatable.dart';

class SettingsEntity extends Equatable {
  const SettingsEntity({
    this.fontScale = 1.0,
    this.wallpaperIndex = 0,
    this.themeMode = 'system',
    this.bubbleColorIndex = 0,
    this.notificationSound = true,
    this.notificationSoundPath,
    this.messagePreview = true,
    this.hideLastSeen = false,
    this.profileVisible = true,
    this.readReceipts = true,
    this.autoDownloadPhotos = 'wifi',
    this.autoDownloadVideos = 'wifi',
    this.autoDownloadDocuments = 'wifi',
    this.autoDownloadVoice = 'wifi',
    this.appLockEnabled = false,
    this.appLockTimeoutSeconds = 0,
    this.smartRepliesEnabled = true,
  });

  final double fontScale;
  final int wallpaperIndex;
  final String themeMode;
  final int bubbleColorIndex;
  final bool notificationSound;
  final String? notificationSoundPath;
  final bool messagePreview;
  final bool hideLastSeen;
  final bool profileVisible;
  final bool readReceipts;
  final String autoDownloadPhotos;
  final String autoDownloadVideos;
  final String autoDownloadDocuments;
  final String autoDownloadVoice;
  final bool appLockEnabled;
  final int appLockTimeoutSeconds;
  final bool smartRepliesEnabled;

  SettingsEntity copyWith({
    double? fontScale,
    int? wallpaperIndex,
    String? themeMode,
    int? bubbleColorIndex,
    bool? notificationSound,
    String? notificationSoundPath,
    bool clearNotificationSoundPath = false,
    bool? messagePreview,
    bool? hideLastSeen,
    bool? profileVisible,
    bool? readReceipts,
    String? autoDownloadPhotos,
    String? autoDownloadVideos,
    String? autoDownloadDocuments,
    String? autoDownloadVoice,
    bool? appLockEnabled,
    int? appLockTimeoutSeconds,
    bool? smartRepliesEnabled,
  }) =>
      SettingsEntity(
        fontScale: fontScale ?? this.fontScale,
        wallpaperIndex: wallpaperIndex ?? this.wallpaperIndex,
        themeMode: themeMode ?? this.themeMode,
        bubbleColorIndex: bubbleColorIndex ?? this.bubbleColorIndex,
        notificationSound: notificationSound ?? this.notificationSound,
        notificationSoundPath: clearNotificationSoundPath
            ? null
            : (notificationSoundPath ?? this.notificationSoundPath),
        messagePreview: messagePreview ?? this.messagePreview,
        hideLastSeen: hideLastSeen ?? this.hideLastSeen,
        profileVisible: profileVisible ?? this.profileVisible,
        readReceipts: readReceipts ?? this.readReceipts,
        autoDownloadPhotos: autoDownloadPhotos ?? this.autoDownloadPhotos,
        autoDownloadVideos: autoDownloadVideos ?? this.autoDownloadVideos,
        autoDownloadDocuments:
            autoDownloadDocuments ?? this.autoDownloadDocuments,
        autoDownloadVoice: autoDownloadVoice ?? this.autoDownloadVoice,
        appLockEnabled: appLockEnabled ?? this.appLockEnabled,
        appLockTimeoutSeconds:
            appLockTimeoutSeconds ?? this.appLockTimeoutSeconds,
        smartRepliesEnabled: smartRepliesEnabled ?? this.smartRepliesEnabled,
      );

  @override
  List<Object?> get props => [
        fontScale,
        wallpaperIndex,
        themeMode,
        bubbleColorIndex,
        notificationSound,
        notificationSoundPath,
        messagePreview,
        hideLastSeen,
        profileVisible,
        readReceipts,
        autoDownloadPhotos,
        autoDownloadVideos,
        autoDownloadDocuments,
        autoDownloadVoice,
        appLockEnabled,
        appLockTimeoutSeconds,
        smartRepliesEnabled,
      ];
}
