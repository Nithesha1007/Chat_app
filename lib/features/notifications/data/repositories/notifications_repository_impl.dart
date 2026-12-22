import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/notifications/data/datasources/notifications_local_data_source.dart';
import 'package:namma_chat/features/notifications/domain/entities/app_notification.dart';
import 'package:namma_chat/features/notifications/domain/repositories/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._dataSource);
  final NotificationsDataSource _dataSource;

  @override
  Future<Either<Failure, List<AppNotification>>> getNotifications() =>
      guard<List<AppNotification>>(() => _dataSource.getAll());

  @override
  Future<Either<Failure, void>> markRead(String id) => guard(() => _dataSource.markRead(id));

  @override
  Future<Either<Failure, void>> markAllRead() => guard(() => _dataSource.markAllRead());

  @override
  Future<Either<Failure, void>> delete(String id) => guard(() => _dataSource.delete(id));

  @override
  Future<Either<Failure, void>> clearAll() => guard(() => _dataSource.clearAll());
}
