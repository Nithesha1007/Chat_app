import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/secret/domain/usecases/secret_usecases.dart';

class SecretSetupState extends Equatable {
  const SecretSetupState({
    this.loading = true,
    this.setupChatIds = const {},
    this.errorMessage,
  });

  final bool loading;
  final Set<String> setupChatIds;
  final String? errorMessage;

  SecretSetupState copyWith({
    bool? loading,
    Set<String>? setupChatIds,
    String? errorMessage,
    bool clearError = false,
  }) =>
      SecretSetupState(
        loading: loading ?? this.loading,
        setupChatIds: setupChatIds ?? this.setupChatIds,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );

  @override
  List<Object?> get props => [loading, setupChatIds, errorMessage];
}

class SecretSetupCubit extends Cubit<SecretSetupState> {
  SecretSetupCubit({
    required ListSecretChatIds listSetupChatIds,
    required SetSecretCodeWord setCodeWord,
    required ChangeSecretCodeWord changeCodeWord,
    required RemoveSecretSpace removeSecretSpace,
    required SendSecretMessage sendSecretMessage,
  })  : _listSetupChatIds = listSetupChatIds,
        _setCodeWord = setCodeWord,
        _changeCodeWord = changeCodeWord,
        _removeSecretSpace = removeSecretSpace,
        _sendSecretMessage = sendSecretMessage,
        super(const SecretSetupState());

  final ListSecretChatIds _listSetupChatIds;
  final SetSecretCodeWord _setCodeWord;
  final ChangeSecretCodeWord _changeCodeWord;
  final RemoveSecretSpace _removeSecretSpace;
  final SendSecretMessage _sendSecretMessage;

  Future<void> load() async {
    final res = await _listSetupChatIds(const NoParams());
    emit(res.fold(
      (f) => state.copyWith(loading: false, errorMessage: f.message),
      (ids) => state.copyWith(
        loading: false,
        setupChatIds: ids.toSet(),
        clearError: true,
      ),
    ));
  }

  Future<bool> setWord(String chatId, String word) async {
    emit(state.copyWith(clearError: true));
    final res = await _setCodeWord(SecretWordParams(chatId: chatId, word: word));
    return await res.fold(
      (f) async {
        emit(state.copyWith(errorMessage: f.message));
        return false;
      },
      (session) async {
        // Demo only: seed 2 encrypted secret messages from the partner bot.
        await _sendSecretMessage(SendSecretParams(
          session: session,
          text: 'Hey! This is our hidden secret space.',
          isMe: false,
        ));
        await _sendSecretMessage(SendSecretParams(
          session: session,
          text: 'Only someone with the code word can read these messages.',
          isMe: false,
        ));
        await load();
        return true;
      },
    );
  }

  Future<bool> changeWord({
    required String chatId,
    required String oldWord,
    required String newWord,
  }) async {
    emit(state.copyWith(clearError: true));
    final res = await _changeCodeWord(ChangeSecretCodeWordParams(
      chatId: chatId,
      oldWord: oldWord,
      newWord: newWord,
    ));
    return await res.fold(
      (f) async {
        emit(state.copyWith(errorMessage: f.message));
        return false;
      },
      (_) async {
        await load();
        return true;
      },
    );
  }

  Future<void> remove(String chatId) async {
    emit(state.copyWith(clearError: true));
    final res = await _removeSecretSpace(IdParams(chatId));
    await res.fold(
      (f) async => emit(state.copyWith(errorMessage: f.message)),
      (_) => load(),
    );
  }
}
