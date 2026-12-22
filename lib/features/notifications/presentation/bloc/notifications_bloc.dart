import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/notifications/domain/entities/app_notification.dart';
import 'package:namma_chat/features/notifications/domain/usecases/notifications_usecases.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();
  @override
  List<Object?> get props => [];
}

class NotificationsStarted extends NotificationsEvent {
  const NotificationsStarted();
}

class NotificationRead extends NotificationsEvent {
  const NotificationRead(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class NotificationsAllRead extends NotificationsEvent {
  const NotificationsAllRead();
}

class NotificationDeleted extends NotificationsEvent {
  const NotificationDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class NotificationsCleared extends NotificationsEvent {
  const NotificationsCleared();
}

class NotificationsState extends Equatable {
  const NotificationsState({this.loading = true, this.items = const []});

  final bool loading;
  final List<AppNotification> items;

  int get unreadCount => items.where((n) => !n.isRead).length;

  @override
  List<Object?> get props => [loading, items];
}

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({
    required GetNotifications getNotifications,
    required MarkNotificationRead markRead,
    required MarkAllNotificationsRead markAllRead,
    required DeleteNotification delete,
    required ClearNotifications clearAll,
  })  : _get = getNotifications,
        _markRead = markRead,
        _markAllRead = markAllRead,
        _delete = delete,
        _clearAll = clearAll,
        super(const NotificationsState()) {
    on<NotificationsStarted>((e, emit) => _load(emit));
    on<NotificationRead>((e, emit) async {
      await _markRead(IdParams(e.id));
      await _load(emit);
    });
    on<NotificationsAllRead>((e, emit) async {
      await _markAllRead(const NoParams());
      await _load(emit);
    });
    on<NotificationDeleted>((e, emit) async {
      await _delete(IdParams(e.id));
      await _load(emit);
    });
    on<NotificationsCleared>((e, emit) async {
      await _clearAll(const NoParams());
      await _load(emit);
    });
  }

  final GetNotifications _get;
  final MarkNotificationRead _markRead;
  final MarkAllNotificationsRead _markAllRead;
  final DeleteNotification _delete;
  final ClearNotifications _clearAll;

  Future<void> _load(Emitter<NotificationsState> emit) async {
    final result = await _get(const NoParams());
    emit(result.fold(
      (_) => const NotificationsState(loading: false),
      (items) => NotificationsState(loading: false, items: items),
    ));
  }
}
