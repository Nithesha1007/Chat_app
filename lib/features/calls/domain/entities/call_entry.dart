import 'package:equatable/equatable.dart';

enum CallDirection { incoming, outgoing, missed }

class CallEntry extends Equatable {
  const CallEntry({
    required this.id,
    this.contactId,
    required this.name,
    required this.isVideo,
    required this.direction,
    required this.time,
    this.durationSeconds = 0,
  });

  final String id;
  final String? contactId;
  final String name;
  final bool isVideo;
  final CallDirection direction;
  final DateTime time;
  final int durationSeconds;

  @override
  List<Object?> get props => [
        id,
        contactId,
        name,
        isVideo,
        direction,
        time,
        durationSeconds,
      ];
}
