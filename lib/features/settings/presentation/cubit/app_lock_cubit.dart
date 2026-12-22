import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:local_auth/local_auth.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';

class AppLockCubit extends Cubit<bool> {
  AppLockCubit() : super(false);

  final LocalAuthentication _auth = LocalAuthentication();
  DateTime? _pausedAt;
  bool _ignoreNextResume = false;
  bool _coldStartChecked = false;
  bool _authenticating = false;

  /// Call right before opening camera/gallery/file picker/share sheet so
  /// returning to the app does not immediately trigger the lock screen.
  void ignoreNextResume() {
    _ignoreNextResume = true;
  }

  void lockOnColdStart(SettingsEntity settings) {
    if (_coldStartChecked) return;
    _coldStartChecked = true;
    if (settings.appLockEnabled && !kIsWeb) {
      emit(true);
    }
  }

  void onPaused() {
    _pausedAt = DateTime.now();
  }

  void onResumed(SettingsEntity settings) {
    if (_ignoreNextResume) {
      _ignoreNextResume = false;
      _pausedAt = null;
      return;
    }
    if (!settings.appLockEnabled || kIsWeb || _pausedAt == null) {
      _pausedAt = null;
      return;
    }
    final elapsed = DateTime.now().difference(_pausedAt!).inSeconds;
    _pausedAt = null;
    if (settings.appLockTimeoutSeconds == 0 ||
        elapsed > settings.appLockTimeoutSeconds) {
      emit(true);
    }
  }

  Future<bool> authenticate({
    String reason = 'Unlock Namma Chat',
  }) async {
    if (kIsWeb) return false;
    if (_authenticating) return false;
    _authenticating = true;
    try {
      ignoreNextResume();
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (ok) emit(false);
      return ok;
    } catch (_) {
      return false;
    } finally {
      _authenticating = false;
    }
  }

  Future<bool> isDeviceSupported() async {
    if (kIsWeb) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  void unlock() => emit(false);
}
