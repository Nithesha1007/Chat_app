import 'dart:typed_data';

import 'package:equatable/equatable.dart';

class SecretMessage extends Equatable {
  const SecretMessage({
    required this.id,
    required this.text,
    required this.time,
    required this.isMe,
  });

  final String id;
  final String text;
  final DateTime time;
  final bool isMe;

  @override
  List<Object?> get props => [id, text, time, isMe];
}

class SecretSession extends Equatable {
  const SecretSession({
    required this.chatId,
    required this.keyBytes,
  });

  final String chatId;
  final Uint8List keyBytes;

  @override
  List<Object?> get props => [chatId, keyBytes];
}
