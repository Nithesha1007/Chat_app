import 'package:equatable/equatable.dart';

enum NotificationType { message, mention, group, system }

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.time,
    this.isRead = false,
    this.conversationId,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime time;
  final bool isRead;

  /// tapping the notification opens this chat
  final String? conversationId;

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        type: type,
        title: title,
        body: body,
        time: time,
        isRead: isRead ?? this.isRead,
        conversationId: conversationId,
      );

  @override
  List<Object?> get props => [id, type, title, body, time, isRead, conversationId];
}
