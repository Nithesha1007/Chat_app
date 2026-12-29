import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namma_chat/core/services/crypto_service.dart';
import 'package:namma_chat/core/theme/app_theme.dart';
import 'package:namma_chat/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:namma_chat/features/chat/data/models/conversation_model.dart';
import 'package:namma_chat/features/chat/data/models/message_model.dart';
import 'package:namma_chat/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/pages/chat_room_page.dart';
import 'package:namma_chat/features/secret/data/datasources/secret_local_data_source.dart';
import 'package:namma_chat/features/secret/data/repositories/secret_repository_impl.dart';
import 'package:namma_chat/features/secret/domain/usecases/secret_usecases.dart';
import 'package:namma_chat/features/secret/presentation/bloc/secret_space_bloc.dart';
import 'package:namma_chat/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:namma_chat/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:namma_chat/features/settings/domain/usecases/settings_usecases.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeChatDataSource extends ChatLocalDataSourceImpl {
  _FakeChatDataSource(super.prefs, this._convs, this._msgs);

  final List<ConversationModel> _convs;
  final Map<String, List<MessageModel>> _msgs;

  @override
  Future<List<ConversationModel>> getConversations() async => _convs;

  @override
  Future<List<MessageModel>> getMessages(String conversationId) async =>
      _msgs[conversationId] ?? [];

  @override
  Future<void> markAsRead(String conversationId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> pumpRoom(
    WidgetTester tester, {
    required String convId,
    required List<ConversationModel> convs,
    required Map<String, List<MessageModel>> msgs,
  }) async {
    final ds = _FakeChatDataSource(prefs, convs, msgs);
    final repo = ChatRepositoryImpl(ds);
    final settingsRepo =
        SettingsRepositoryImpl(SettingsLocalDataSourceImpl(prefs));
    final secretRepo = SecretRepositoryImpl(
      SecretLocalDataSourceImpl(prefs, CryptoService()),
    );

    final listBloc = ChatListBloc(
      getConversations: GetConversations(repo),
      togglePin: TogglePin(repo),
      toggleArchive: ToggleArchive(repo),
      deleteConversation: DeleteConversation(repo),
      searchMessages: SearchMessages(repo),
      toggleMute: ToggleMute(repo),
      toggleBlock: ToggleBlock(repo),
      clearChat: ClearChat(repo),
      markAsRead: MarkAsRead(repo),
    )..add(const ChatListStarted());

    final roomBloc = ChatRoomBloc(
      getMessages: GetMessages(repo),
      sendMessage: SendMessage(repo),
      markAsRead: MarkAsRead(repo),
      editMessage: EditMessage(repo),
      deleteMessage: DeleteMessage(repo),
      toggleReaction: ToggleReaction(repo),
      updateMessageStatus: UpdateMessageStatus(repo),
      toggleStar: ToggleStar(repo),
      saveTranscript: SaveTranscript(repo),
      addVoiceReaction: AddVoiceReaction(repo),
      addDoodleReaction: AddDoodleReaction(repo),
      votePoll: VotePoll(repo),
      recordChallengeTap: RecordChallengeTap(repo),
    )..add(ChatRoomStarted(convId));

    final settingsCubit = SettingsCubit(
      getSettings: GetSettings(settingsRepo),
      saveSettings: SaveSettings(settingsRepo),
    )..load();

    final secretBloc = SecretSpaceBloc(
      isSetUp: IsSecretSetUp(secretRepo),
      verify: VerifySecretCodeWord(secretRepo),
      getMessages: GetSecretMessages(secretRepo),
      sendMessage: SendSecretMessage(secretRepo),
      deleteMessage: DeleteSecretMessage(secretRepo),
      clearMessages: ClearSecretMessages(secretRepo),
    )..add(SecretSpaceInitialized(convId));

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: listBloc),
          BlocProvider.value(value: roomBloc),
          BlocProvider.value(value: settingsCubit),
          BlocProvider.value(value: secretBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: ChatRoomPage(conversationId: convId),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('1-1 chat opens without context.select assertion',
      (tester) async {
    final now = DateTime.now();
    await pumpRoom(
      tester,
      convId: 'c1',
      convs: [
        ConversationModel(
          id: 'c1',
          name: 'Priya',
          lastMessage: 'Hey!',
          lastMessageTime: now,
          isOnline: true,
        ),
      ],
      msgs: {
        'c1': [
          MessageModel(
            id: 'm1',
            conversationId: 'c1',
            text: 'Hey!',
            time: now.subtract(const Duration(minutes: 2)),
            isMe: false,
          ),
          MessageModel(
            id: 'm2',
            conversationId: 'c1',
            text: 'Hello Priya!',
            time: now,
            isMe: true,
            replyToId: 'm1',
            replyToText: 'Hey!',
          ),
        ],
      },
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Priya'), findsAtLeastNWidgets(1));
    expect(find.text('Hello Priya!'), findsOneWidget);
  });

  testWidgets('Group chat with replies, voice, system, @mention opens cleanly',
      (tester) async {
    final now = DateTime.now();
    await pumpRoom(
      tester,
      convId: 'g1',
      convs: [
        ConversationModel(
          id: 'g1',
          name: 'Flutter Devs',
          lastMessage: 'Let us ship it',
          lastMessageTime: now,
          isGroup: true,
          members: const [
            GroupMember(id: 'me', name: 'You', isAdmin: true),
            GroupMember(id: 'u2', name: 'Arun'),
            GroupMember(id: 'u3', name: 'Priya'),
          ],
        ),
      ],
      msgs: {
        'g1': [
          MessageModel(
            id: 's1',
            conversationId: 'g1',
            text: 'You created group "Flutter Devs"',
            time: now.subtract(const Duration(minutes: 10)),
            isMe: false,
            type: MessageType.system,
          ),
          MessageModel(
            id: 'gm1',
            conversationId: 'g1',
            text: 'Hey @Arun check this out!',
            time: now.subtract(const Duration(minutes: 5)),
            isMe: false,
            senderName: 'Priya',
          ),
          MessageModel(
            id: 'gm2',
            conversationId: 'g1',
            text: 'On it!',
            time: now.subtract(const Duration(minutes: 3)),
            isMe: true,
            replyToId: 'gm1',
            replyToText: 'Hey @Arun check this out!',
            replyToSender: 'Priya',
          ),
          MessageModel(
            id: 'gm3',
            conversationId: 'g1',
            text: '',
            time: now,
            isMe: false,
            senderName: 'Arun',
            type: MessageType.voice,
            mediaPath: '/nonexistent/voice.m4a',
            durationMs: 4200,
          ),
        ],
      },
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Flutter Devs'), findsOneWidget);
    expect(find.text('You created group "Flutter Devs"'), findsOneWidget);
  });
}
