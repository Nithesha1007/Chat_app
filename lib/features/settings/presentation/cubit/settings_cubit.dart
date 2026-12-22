import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/domain/usecases/settings_usecases.dart';

/// The state IS the settings object. Any page can do:
///   cubit.update(cubit.state.copyWith(hideLastSeen: true));
class SettingsCubit extends Cubit<SettingsEntity> {
  SettingsCubit({required GetSettings getSettings, required SaveSettings saveSettings})
      : _getSettings = getSettings,
        _saveSettings = saveSettings,
        super(const SettingsEntity());

  final GetSettings _getSettings;
  final SaveSettings _saveSettings;

  Future<void> load() async {
    final result = await _getSettings(const NoParams());
    result.fold((_) {}, emit);
  }

  Future<void> update(SettingsEntity settings) async {
    emit(settings); // UI changes instantly
    await _saveSettings(settings); // then it is saved
  }
}
