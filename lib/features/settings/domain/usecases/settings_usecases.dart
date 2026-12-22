import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/domain/repositories/settings_repository.dart';

class GetSettings implements UseCase<SettingsEntity, NoParams> {
  GetSettings(this._repo);
  final SettingsRepository _repo;
  @override
  Future<Either<Failure, SettingsEntity>> call(NoParams p) => _repo.getSettings();
}

class SaveSettings implements UseCase<void, SettingsEntity> {
  SaveSettings(this._repo);
  final SettingsRepository _repo;
  @override
  Future<Either<Failure, void>> call(SettingsEntity p) => _repo.saveSettings(p);
}
