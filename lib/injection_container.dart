import 'package:get_it/get_it.dart';
import 'package:namma_chat/core/services/audio_playback_controller.dart';
import 'package:namma_chat/core/services/crypto_service.dart';
import 'package:namma_chat/core/services/local_data_cleaner.dart';
import 'package:namma_chat/core/services/notification_sound_service.dart';
import 'package:namma_chat/features/ai/data/datasources/ai_mock_data_source.dart';
import 'package:namma_chat/features/ai/data/repositories/ai_repository_impl.dart';
import 'package:namma_chat/features/ai/domain/repositories/ai_repository.dart';
import 'package:namma_chat/features/ai/domain/usecases/get_ai_reply.dart';
import 'package:namma_chat/features/ai/domain/usecases/run_ai_tool.dart';
import 'package:namma_chat/features/ai/presentation/bloc/ai_bloc.dart';
import 'package:namma_chat/features/ai/presentation/cubit/ai_tools_cubit.dart';
import 'package:namma_chat/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:namma_chat/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:namma_chat/features/auth/domain/repositories/auth_repository.dart';
import 'package:namma_chat/features/auth/domain/usecases/change_password.dart';
import 'package:namma_chat/features/auth/domain/usecases/delete_account.dart';
import 'package:namma_chat/features/auth/domain/usecases/get_current_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/login_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/logout_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/sign_up_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/update_profile.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:namma_chat/features/calls/data/datasources/calls_local_data_source.dart';
import 'package:namma_chat/features/calls/data/repositories/calls_repository_impl.dart';
import 'package:namma_chat/features/calls/domain/repositories/calls_repository.dart';
import 'package:namma_chat/features/calls/domain/usecases/calls_usecases.dart';
import 'package:namma_chat/features/calls/presentation/bloc/calls_bloc.dart';
import 'package:namma_chat/features/canvas/data/datasources/canvas_local_data_source.dart';
import 'package:namma_chat/features/canvas/data/repositories/canvas_repository_impl.dart';
import 'package:namma_chat/features/canvas/domain/repositories/canvas_repository.dart';
import 'package:namma_chat/features/canvas/domain/usecases/canvas_usecases.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_editor_bloc.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_list_bloc.dart';
import 'package:namma_chat/features/auth/presentation/cubit/change_password_cubit.dart';
import 'package:namma_chat/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:namma_chat/features/chat/data/datasources/reaction_prefs_store.dart';
import 'package:namma_chat/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:namma_chat/features/chat/domain/repositories/chat_repository.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';
import 'package:namma_chat/features/chat/domain/usecases/group_usecases.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_info_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/group_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/starred_messages_bloc.dart';
import 'package:namma_chat/features/chat/presentation/cubit/selected_chat_cubit.dart';
import 'package:namma_chat/features/contacts/data/datasources/contacts_local_data_source.dart';
import 'package:namma_chat/features/contacts/data/repositories/contacts_repository_impl.dart';
import 'package:namma_chat/features/contacts/domain/repositories/contacts_repository.dart';
import 'package:namma_chat/features/contacts/domain/usecases/contacts_usecases.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/notifications/data/datasources/notifications_local_data_source.dart';
import 'package:namma_chat/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:namma_chat/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:namma_chat/features/notifications/domain/usecases/notifications_usecases.dart';
import 'package:namma_chat/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:namma_chat/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:namma_chat/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:namma_chat/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:namma_chat/features/onboarding/domain/usecases/complete_onboarding.dart';
import 'package:namma_chat/features/onboarding/domain/usecases/is_onboarding_completed.dart';
import 'package:namma_chat/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:namma_chat/features/puzzles/data/datasources/puzzle_local_data_source.dart';
import 'package:namma_chat/features/puzzles/data/repositories/puzzle_repository_impl.dart';
import 'package:namma_chat/features/puzzles/domain/repositories/puzzle_repository.dart';
import 'package:namma_chat/features/puzzles/domain/usecases/puzzle_usecases.dart';
import 'package:namma_chat/features/rooms/data/datasources/room_local_data_source.dart';
import 'package:namma_chat/features/rooms/data/repositories/room_repository_impl.dart';
import 'package:namma_chat/features/rooms/domain/repositories/room_repository.dart';
import 'package:namma_chat/features/rooms/domain/usecases/room_usecases.dart';
import 'package:namma_chat/features/secret/data/datasources/secret_local_data_source.dart';
import 'package:namma_chat/features/secret/data/repositories/secret_repository_impl.dart';
import 'package:namma_chat/features/secret/domain/repositories/secret_repository.dart';
import 'package:namma_chat/features/secret/domain/usecases/secret_usecases.dart';
import 'package:namma_chat/features/secret/presentation/bloc/secret_space_bloc.dart';
import 'package:namma_chat/features/secret/presentation/cubit/secret_setup_cubit.dart';
import 'package:namma_chat/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:namma_chat/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:namma_chat/features/settings/domain/repositories/settings_repository.dart';
import 'package:namma_chat/features/settings/domain/usecases/settings_usecases.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:namma_chat/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:namma_chat/features/storage/presentation/bloc/storage_bloc.dart';
import 'package:namma_chat/features/stories/data/datasources/stories_local_data_source.dart';
import 'package:namma_chat/features/stories/data/repositories/stories_repository_impl.dart';
import 'package:namma_chat/features/stories/domain/repositories/stories_repository.dart';
import 'package:namma_chat/features/stories/domain/usecases/stories_usecases.dart';
import 'package:namma_chat/features/stories/presentation/bloc/stories_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  // ---------- Data sources (Phase 2: swap these for Firebase) ----------
  sl.registerLazySingleton<AuthLocalDataSource>(() => AuthLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<OnboardingLocalDataSource>(() => OnboardingLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<ChatDataSource>(() => ChatLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<ContactsDataSource>(() => ContactsLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<SettingsLocalDataSource>(() => SettingsLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<AiDataSource>(() => AiMockDataSource());
  sl.registerLazySingleton<NotificationsDataSource>(
      () => NotificationsLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<StoriesDataSource>(
      () => StoriesLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<CallsDataSource>(
      () => CallsLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<SecretDataSource>(
      () => SecretLocalDataSourceImpl(sl(), sl()));
  sl.registerLazySingleton<CanvasDataSource>(
      () => CanvasLocalDataSourceImpl(sl()));
  sl.registerLazySingleton<PuzzleDataSource>(
      () => PuzzleLocalDataSourceImpl(sl(), sl()));
  sl.registerLazySingleton<RoomDataSource>(
      () => RoomLocalDataSourceImpl(sl()));

  // ---------- Repositories ----------
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
  sl.registerLazySingleton<OnboardingRepository>(() => OnboardingRepositoryImpl(sl()));
  sl.registerLazySingleton<ChatRepository>(() => ChatRepositoryImpl(sl()));
  sl.registerLazySingleton<ContactsRepository>(() => ContactsRepositoryImpl(sl()));
  sl.registerLazySingleton<SettingsRepository>(() => SettingsRepositoryImpl(sl()));
  sl.registerLazySingleton<AiRepository>(() => AiRepositoryImpl(sl()));
  sl.registerLazySingleton<NotificationsRepository>(
      () => NotificationsRepositoryImpl(sl()));
  sl.registerLazySingleton<StoriesRepository>(
      () => StoriesRepositoryImpl(sl()));
  sl.registerLazySingleton<CallsRepository>(
      () => CallsRepositoryImpl(sl()));
  sl.registerLazySingleton<SecretRepository>(
      () => SecretRepositoryImpl(sl()));
  sl.registerLazySingleton<CanvasRepository>(
      () => CanvasRepositoryImpl(sl()));
  sl.registerLazySingleton<PuzzleRepository>(
      () => PuzzleRepositoryImpl(sl()));
  sl.registerLazySingleton<RoomRepository>(
      () => RoomRepositoryImpl(sl()));

  // ---------- Services (shared by many screens) ----------
  sl.registerLazySingleton(() => AudioPlaybackController());
  sl.registerLazySingleton(() => NotificationSoundService());
  sl.registerLazySingleton(() => AppLockCubit());
  sl.registerLazySingleton(() => LocalDataCleaner(sl()));
  sl.registerLazySingleton(() => CryptoService());

  // ---------- Use cases ----------
  sl.registerLazySingleton(() => LoginUser(sl()));
  sl.registerLazySingleton(() => SignUpUser(sl()));
  sl.registerLazySingleton(() => LogoutUser(sl()));
  sl.registerLazySingleton(() => GetCurrentUser(sl()));
  sl.registerLazySingleton(() => UpdateProfile(sl()));
  sl.registerLazySingleton(() => ChangePassword(sl()));
  sl.registerLazySingleton(() => DeleteAccount(sl()));

  sl.registerLazySingleton(() => CompleteOnboarding(sl()));
  sl.registerLazySingleton(() => IsOnboardingCompleted(sl()));

  sl.registerLazySingleton(() => GetConversations(sl()));
  sl.registerLazySingleton(() => GetMessages(sl()));
  sl.registerLazySingleton(() => SendMessage(sl()));
  sl.registerLazySingleton(() => TogglePin(sl()));
  sl.registerLazySingleton(() => ToggleArchive(sl()));
  sl.registerLazySingleton(() => MarkAsRead(sl()));
  sl.registerLazySingleton(() => DeleteConversation(sl()));
  sl.registerLazySingleton(() => StartConversation(sl()));
  sl.registerLazySingleton(() => EditMessage(sl()));
  sl.registerLazySingleton(() => DeleteMessage(sl()));
  sl.registerLazySingleton(() => ToggleReaction(sl()));
  sl.registerLazySingleton(() => AddVoiceReaction(sl()));
  sl.registerLazySingleton(() => AddDoodleReaction(sl()));
  sl.registerLazySingleton(() => VotePoll(sl()));
  sl.registerLazySingleton(() => RecordChallengeTap(sl()));
  sl.registerLazySingleton(() => ReactionPrefsStore(sl()));

  sl.registerLazySingleton(() => GetBoards(sl()));
  sl.registerLazySingleton(() => CreateBoard(sl()));
  sl.registerLazySingleton(() => SaveBoard(sl()));
  sl.registerLazySingleton(() => DeleteBoard(sl()));
  sl.registerLazySingleton(() => DuplicateBoard(sl()));
  sl.registerLazySingleton(() => RenameBoard(sl()));
  sl.registerLazySingleton(() => GetVersions(sl()));
  sl.registerLazySingleton(() => SaveVersion(sl()));
  sl.registerLazySingleton(() => RestoreVersion(sl()));
  sl.registerLazySingleton(() => AddCanvasMember(sl()));
  sl.registerLazySingleton(() => RemoveCanvasMember(sl()));

  sl.registerLazySingleton(() => CreatePuzzleMessage(sl()));
  sl.registerLazySingleton(() => SolvePuzzle(sl()));
  sl.registerLazySingleton(() => RequestHint(sl()));
  sl.registerLazySingleton(() => GetPuzzleHistory(sl()));
  sl.registerLazySingleton(() => GetPuzzleStats(sl()));

  sl.registerLazySingleton(() => GetRooms(sl()));
  sl.registerLazySingleton(() => CreateRoom(sl()));
  sl.registerLazySingleton(() => UpdateRoom(sl()));
  sl.registerLazySingleton(() => DeleteRoom(sl()));
  sl.registerLazySingleton(() => JoinRoom(sl()));
  sl.registerLazySingleton(() => LeaveRoom(sl()));
  sl.registerLazySingleton(() => SaveAvatar(sl()));
  sl.registerLazySingleton(() => GetAvatar(sl()));
  sl.registerLazySingleton(() => KickMember(sl()));
  sl.registerLazySingleton(() => MuteMember(sl()));
  sl.registerLazySingleton(() => SetMemberRole(sl()));
  sl.registerLazySingleton(() => ReportMember(sl()));
  sl.registerLazySingleton(() => UpdateMessageStatus(sl()));
  sl.registerLazySingleton(() => ToggleStar(sl()));
  sl.registerLazySingleton(() => GetStarredMessages(sl()));
  sl.registerLazySingleton(() => ToggleMute(sl()));
  sl.registerLazySingleton(() => ToggleBlock(sl()));
  sl.registerLazySingleton(() => ClearChat(sl()));
  sl.registerLazySingleton(() => SearchMessages(sl()));
  sl.registerLazySingleton(() => RenameConversationByContact(sl()));
  sl.registerLazySingleton(() => GetMediaItems(sl()));
  sl.registerLazySingleton(() => DeleteMediaFiles(sl()));
  sl.registerLazySingleton(() => ClearMediaOfChat(sl()));
  sl.registerLazySingleton(() => SaveTranscript(sl()));

  sl.registerLazySingleton(() => CreateGroup(sl()));
  sl.registerLazySingleton(() => UpdateGroupInfo(sl()));
  sl.registerLazySingleton(() => AddGroupMembers(sl()));
  sl.registerLazySingleton(() => RemoveGroupMember(sl()));
  sl.registerLazySingleton(() => SetGroupAdmin(sl()));
  sl.registerLazySingleton(() => LeaveGroup(sl()));

  sl.registerLazySingleton(() => GetNotifications(sl()));
  sl.registerLazySingleton(() => MarkNotificationRead(sl()));
  sl.registerLazySingleton(() => MarkAllNotificationsRead(sl()));
  sl.registerLazySingleton(() => DeleteNotification(sl()));
  sl.registerLazySingleton(() => ClearNotifications(sl()));

  sl.registerLazySingleton(() => GetContacts(sl()));
  sl.registerLazySingleton(() => AddContact(sl()));
  sl.registerLazySingleton(() => UpdateContact(sl()));
  sl.registerLazySingleton(() => DeleteContact(sl()));

  sl.registerLazySingleton(() => GetSettings(sl()));
  sl.registerLazySingleton(() => SaveSettings(sl()));

  sl.registerLazySingleton(() => GetStories(sl()));
  sl.registerLazySingleton(() => AddTextStory(sl()));
  sl.registerLazySingleton(() => AddImageStory(sl()));
  sl.registerLazySingleton(() => MarkStorySeen(sl()));

  sl.registerLazySingleton(() => GetCalls(sl()));
  sl.registerLazySingleton(() => AddCall(sl()));
  sl.registerLazySingleton(() => DeleteCall(sl()));
  sl.registerLazySingleton(() => ClearCalls(sl()));

  sl.registerLazySingleton(() => IsSecretSetUp(sl()));
  sl.registerLazySingleton(() => SetSecretCodeWord(sl()));
  sl.registerLazySingleton(() => VerifySecretCodeWord(sl()));
  sl.registerLazySingleton(() => ChangeSecretCodeWord(sl()));
  sl.registerLazySingleton(() => RemoveSecretSpace(sl()));
  sl.registerLazySingleton(() => ListSecretChatIds(sl()));
  sl.registerLazySingleton(() => GetSecretMessages(sl()));
  sl.registerLazySingleton(() => SendSecretMessage(sl()));
  sl.registerLazySingleton(() => DeleteSecretMessage(sl()));
  sl.registerLazySingleton(() => ClearSecretMessages(sl()));

  sl.registerLazySingleton(() => GetAiReply(sl()));
  sl.registerLazySingleton(() => RunAiTool(sl()));

  // ---------- Blocs / Cubits ----------
  sl.registerFactory(() => AuthBloc(
        loginUser: sl(),
        signUpUser: sl(),
        logoutUser: sl(),
        getCurrentUser: sl(),
        updateProfile: sl(),
        deleteAccount: sl(),
        localDataCleaner: sl(),
      ));
  sl.registerFactory(() => SplashCubit(isOnboardingCompleted: sl(), getCurrentUser: sl()));
  sl.registerFactory(() => OnboardingCubit(sl()));
  sl.registerFactory(() => ChatListBloc(
        getConversations: sl(),
        togglePin: sl(),
        toggleArchive: sl(),
        markAsRead: sl(),
        deleteConversation: sl(),
        toggleMute: sl(),
        toggleBlock: sl(),
        clearChat: sl(),
        searchMessages: sl(),
      ));
  sl.registerFactory(() => GroupBloc(
        createGroup: sl(),
        updateGroupInfo: sl(),
        addGroupMembers: sl(),
        removeGroupMember: sl(),
        setGroupAdmin: sl(),
        leaveGroup: sl(),
      ));
  sl.registerFactory(() => NotificationsBloc(
        getNotifications: sl(),
        markRead: sl(),
        markAllRead: sl(),
        delete: sl(),
        clearAll: sl(),
      ));
  sl.registerFactory(() => ChatRoomBloc(
        getMessages: sl(),
        sendMessage: sl(),
        markAsRead: sl(),
        editMessage: sl(),
        deleteMessage: sl(),
        toggleReaction: sl(),
        updateMessageStatus: sl(),
        toggleStar: sl(),
        saveTranscript: sl(),
        addVoiceReaction: sl(),
        addDoodleReaction: sl(),
        votePoll: sl(),
        recordChallengeTap: sl(),
      ));
  sl.registerFactory(() => ChatInfoBloc(sl()));
  sl.registerFactory(() => StarredMessagesBloc(
        getStarredMessages: sl(),
        toggleStar: sl(),
      ));
  sl.registerFactory(() => ContactsBloc(
        getContacts: sl(),
        addContact: sl(),
        updateContact: sl(),
        deleteContact: sl(),
        startConversation: sl(),
        renameConversationByContact: sl(),
        toggleBlock: sl(),
      ));
  sl.registerFactory(() => SettingsCubit(getSettings: sl(), saveSettings: sl()));
  sl.registerFactory(() => ChangePasswordCubit(sl()));
  sl.registerFactory(() => StorageBloc(
        getMediaItems: sl(),
        deleteMediaFiles: sl(),
        clearMediaOfChat: sl(),
      ));
  sl.registerFactory(() => StoriesBloc(
        getStories: sl(),
        addTextStory: sl(),
        addImageStory: sl(),
        markSeen: sl(),
      ));
  sl.registerFactory(() => CallsBloc(
        getCalls: sl(),
        addCall: sl(),
        deleteCall: sl(),
        clearCalls: sl(),
      ));
  sl.registerFactory(() => AiBloc(sl()));
  sl.registerFactory(() => AiToolsCubit(sl()));
  sl.registerFactory(() => SelectedChatCubit());
  sl.registerFactory(() => SecretSpaceBloc(
        isSetUp: sl(),
        verify: sl(),
        getMessages: sl(),
        sendMessage: sl(),
        deleteMessage: sl(),
        clearMessages: sl(),
      ));
  sl.registerFactory(() => SecretSetupCubit(
        listSetupChatIds: sl(),
        setCodeWord: sl(),
        changeCodeWord: sl(),
        removeSecretSpace: sl(),
        sendSecretMessage: sl(),
      ));
  sl.registerFactory(() => CanvasListBloc(
        getBoards: sl(),
        createBoard: sl(),
        deleteBoard: sl(),
        duplicateBoard: sl(),
        renameBoard: sl(),
      ));
  sl.registerFactory(() => CanvasEditorBloc(sl()));
}
