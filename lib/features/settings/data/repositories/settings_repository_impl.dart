import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._dataSource);
  final SettingsLocalDataSource _dataSource;

  @override
  Future<Either<Failure, SettingsEntity>> getSettings() =>
      guard<SettingsEntity>(() => _dataSource.getSettings());

  @override
  Future<Either<Failure, void>> saveSettings(SettingsEntity settings) =>
      guard(() => _dataSource.saveSettings(settings));
}
