import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';

class CallModel extends CallEntry {
  const CallModel({
    required super.id,
    super.contactId,
    required super.name,
    required super.isVideo,
    required super.direction,
    required super.time,
    super.durationSeconds,
  });

  factory CallModel.fromEntity(CallEntry e) => CallModel(
        id: e.id,
        contactId: e.contactId,
        name: e.name,
        isVideo: e.isVideo,
        direction: e.direction,
        time: e.time,
        durationSeconds: e.durationSeconds,
      );

  factory CallModel.fromJson(Map<String, dynamic> json) => CallModel(
        id: json['id'] as String,
        contactId: json['contactId'] as String?,
        name: json['name'] as String,
        isVideo: (json['isVideo'] as bool?) ?? false,
        direction: CallDirection.values.firstWhere(
          (d) => d.name == json['direction'],
          orElse: () => CallDirection.outgoing,
        ),
        time: DateTime.fromMillisecondsSinceEpoch(
          (json['time'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        ),
        durationSeconds: (json['durationSeconds'] as int?) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'contactId': contactId,
        'name': name,
        'isVideo': isVideo,
        'direction': direction.name,
        'time': time.millisecondsSinceEpoch,
        'durationSeconds': durationSeconds,
      };
}
