import 'package:equatable/equatable.dart';

class AiMessageEntity extends Equatable {
  const AiMessageEntity({
    required this.id,
    required this.text,
    required this.time,
    required this.isUser,
  });

  final String id;
  final String text;
  final DateTime time;
  final bool isUser;

  @override
  List<Object?> get props => [id, text, time, isUser];
}
