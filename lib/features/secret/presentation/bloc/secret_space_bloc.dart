import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/secret/domain/entities/secret_entities.dart';
import 'package:namma_chat/features/secret/domain/usecases/secret_usecases.dart';

sealed class SecretSpaceEvent extends Equatable {
  const SecretSpaceEvent();
  @override
  List<Object?> get props => [];
}

class SecretSpaceInitialized extends SecretSpaceEvent {
  const SecretSpaceInitialized(this.chatId);
  final String chatId;
  @override
  List<Object?> get props => [chatId];
}

class SecretLocked extends SecretSpaceEvent {
  const SecretLocked();
}

class SecretMessageSent extends SecretSpaceEvent {
  const SecretMessageSent(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class SecretMessageDeleted extends SecretSpaceEvent {
  const SecretMessageDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class SecretCleared extends SecretSpaceEvent {
  const SecretCleared();
}

class SecretInteraction extends SecretSpaceEvent {
  const SecretInteraction();
}

class _SecretTicked extends SecretSpaceEvent {
  const _SecretTicked();
}

class _SecretBotReplied extends SecretSpaceEvent {
  const _SecretBotReplied(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class _SecretUnlocked extends SecretSpaceEvent {
  const _SecretUnlocked(this.session, this.messages, this.done);
  final SecretSession session;
  final List<SecretMessage> messages;
  final Completer<void> done;
  @override
  List<Object?> get props => [session, messages];
}

enum SecretLockStatus { locked, unlocking, unlocked }

class SecretSpaceState extends Equatable {
  const SecretSpaceState({
    this.status = SecretLockStatus.locked,
    this.session,
    this.messages = const [],
    this.secondsLeft = 60,
    this.isPartnerTyping = false,
  });

  final SecretLockStatus status;
  final SecretSession? session;
  final List<SecretMessage> messages;
  final int secondsLeft;
  final bool isPartnerTyping;

  bool get isUnlocked => status == SecretLockStatus.unlocked;

  SecretSpaceState copyWith({
    SecretLockStatus? status,
    SecretSession? session,
    bool clearSession = false,
    List<SecretMessage>? messages,
    int? secondsLeft,
    bool? isPartnerTyping,
  }) =>
      SecretSpaceState(
        status: status ?? this.status,
        session: clearSession ? null : (session ?? this.session),
        messages: messages ?? this.messages,
        secondsLeft: secondsLeft ?? this.secondsLeft,
        isPartnerTyping: isPartnerTyping ?? this.isPartnerTyping,
      );

  @override
  List<Object?> get props => [
        status,
        session,
        messages,
        secondsLeft,
        isPartnerTyping,
      ];
}

class SecretSpaceBloc extends Bloc<SecretSpaceEvent, SecretSpaceState> {
  SecretSpaceBloc({
    required IsSecretSetUp isSetUp,
    required VerifySecretCodeWord verify,
    required GetSecretMessages getMessages,
    required SendSecretMessage sendMessage,
    required DeleteSecretMessage deleteMessage,
    required ClearSecretMessages clearMessages,
  })  : _isSetUp = isSetUp,
        _verify = verify,
        _getMessages = getMessages,
        _sendMessage = sendMessage,
        _deleteMessage = deleteMessage,
        _clearMessages = clearMessages,
        super(const SecretSpaceState()) {
    on<SecretSpaceInitialized>((e, emit) => _chatId = e.chatId);
    on<SecretLocked>(_onLocked);
    on<SecretMessageSent>(_onSent);
    on<SecretMessageDeleted>(_onDeleted);
    on<SecretCleared>(_onCleared);
    on<SecretInteraction>(_onInteraction);
    on<_SecretTicked>(_onTicked);
    on<_SecretBotReplied>(_onBotReplied);
    on<_SecretUnlocked>((e, emit) {
      emit(SecretSpaceState(
        status: SecretLockStatus.unlocked,
        session: e.session,
        messages: e.messages,
        secondsLeft: 60,
      ));
      _startTimer();
      if (!e.done.isCompleted) e.done.complete();
    });
  }

  final IsSecretSetUp _isSetUp;
  final VerifySecretCodeWord _verify;
  final GetSecretMessages _getMessages;
  final SendSecretMessage _sendMessage;
  final DeleteSecretMessage _deleteMessage;
  final ClearSecretMessages _clearMessages;

  String _chatId = '';
  Timer? _countdown;
  Timer? _replyTimer;
  int _botIdx = 0;

  static const _botReplies = [
    'Got it, keeping this just between us.',
    'Noted! Locked and safe here.',
    'See you there, nobody else can read this.',
  ];

  /// Returns true ONLY if the chat is set up, [text] is a single token (4-32 chars, no spaces),
  /// and verification succeeds. Otherwise returns false immediately.
  Future<bool> tryUnlock(String text) async {
    final trimmed = text.trim();
    if (_chatId.isEmpty ||
        trimmed.length < 4 ||
        trimmed.length > 32 ||
        trimmed.contains(RegExp(r'\s'))) {
      return false;
    }

    final setupRes = await _isSetUp(IdParams(_chatId));
    final isSetup = setupRes.fold((_) => false, (v) => v);
    if (!isSetup) return false;

    final verifyRes = await _verify(
      SecretWordParams(chatId: _chatId, word: trimmed),
    );
    final session = verifyRes.fold((_) => null, (s) => s);
    if (session == null) return false;

    final msgsRes = await _getMessages(session);
    final msgs = msgsRes.fold((_) => <SecretMessage>[], (list) => list);

    final done = Completer<void>();
    add(_SecretUnlocked(session, msgs, done));
    await done.future;
    return true;
  }

  void _startTimer() {
    _countdown?.cancel();
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) add(const _SecretTicked());
    });
  }

  void _resetIdle() {
    if (!state.isUnlocked) return;
    _startTimer();
  }

  void _onLocked(SecretLocked e, Emitter<SecretSpaceState> emit) {
    _countdown?.cancel();
    _replyTimer?.cancel();
    emit(const SecretSpaceState(status: SecretLockStatus.locked));
  }

  void _onInteraction(SecretInteraction e, Emitter<SecretSpaceState> emit) {
    if (!state.isUnlocked) return;
    _resetIdle();
    emit(state.copyWith(secondsLeft: 60));
  }

  void _onTicked(_SecretTicked e, Emitter<SecretSpaceState> emit) {
    if (!state.isUnlocked) return;
    final next = state.secondsLeft - 1;
    if (next <= 0) {
      add(const SecretLocked());
    } else {
      emit(state.copyWith(secondsLeft: next));
    }
  }

  Future<void> _onSent(
    SecretMessageSent e,
    Emitter<SecretSpaceState> emit,
  ) async {
    final session = state.session;
    if (session == null || e.text.trim().isEmpty) return;
    _resetIdle();
    await _sendMessage(
      SendSecretParams(session: session, text: e.text.trim(), isMe: true),
    );
    final msgs = (await _getMessages(session))
        .fold((_) => state.messages, (list) => list);
    emit(state.copyWith(
      messages: msgs,
      secondsLeft: 60,
      isPartnerTyping: true,
    ));

    _replyTimer?.cancel();
    _replyTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!isClosed && state.isUnlocked) {
        final reply = _botReplies[_botIdx % _botReplies.length];
        _botIdx++;
        add(_SecretBotReplied(reply));
      }
    });
  }

  Future<void> _onBotReplied(
    _SecretBotReplied e,
    Emitter<SecretSpaceState> emit,
  ) async {
    final session = state.session;
    if (session == null || !state.isUnlocked) return;
    await _sendMessage(
      SendSecretParams(session: session, text: e.text, isMe: false),
    );
    final msgs = (await _getMessages(session))
        .fold((_) => state.messages, (list) => list);
    emit(state.copyWith(messages: msgs, isPartnerTyping: false));
  }

  Future<void> _onDeleted(
    SecretMessageDeleted e,
    Emitter<SecretSpaceState> emit,
  ) async {
    final session = state.session;
    if (session == null) return;
    _resetIdle();
    await _deleteMessage(DeleteSecretParams(session: session, id: e.id));
    final msgs = (await _getMessages(session))
        .fold((_) => state.messages, (list) => list);
    emit(state.copyWith(messages: msgs, secondsLeft: 60));
  }

  Future<void> _onCleared(
    SecretCleared e,
    Emitter<SecretSpaceState> emit,
  ) async {
    final session = state.session;
    if (session == null) return;
    _resetIdle();
    await _clearMessages(session);
    emit(state.copyWith(messages: const [], secondsLeft: 60));
  }

  @override
  Future<void> close() {
    _countdown?.cancel();
    _replyTimer?.cancel();
    return super.close();
  }
}
