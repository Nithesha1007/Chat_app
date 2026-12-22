import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/notifications/domain/entities/app_notification.dart';
import 'package:namma_chat/features/notifications/domain/repositories/notifications_repository.dart';

class GetNotifications implements UseCase<List<AppNotification>, NoParams> {
  GetNotifications(this._repo);
  final NotificationsRepository _repo;
  @override
  Future<Either<Failure, List<AppNotification>>> call(NoParams p) =>
      _repo.getNotifications();
}

class MarkNotificationRead implements UseCase<void, IdParams> {
  MarkNotificationRead(this._repo);
  final NotificationsRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.markRead(p.id);
}

class MarkAllNotificationsRead implements UseCase<void, NoParams> {
  MarkAllNotificationsRead(this._repo);
  final NotificationsRepository _repo;
  @override
  Future<Either<Failure, void>> call(NoParams p) => _repo.markAllRead();
}

class DeleteNotification implements UseCase<void, IdParams> {
  DeleteNotification(this._repo);
  final NotificationsRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.delete(p.id);
}

class ClearNotifications implements UseCase<void, NoParams> {
  ClearNotifications(this._repo);
  final NotificationsRepository _repo;
  @override
  Future<Either<Failure, void>> call(NoParams p) => _repo.clearAll();
}
