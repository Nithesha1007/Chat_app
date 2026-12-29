import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/presentation/cubit/ai_tools_cubit.dart';
import 'package:namma_chat/features/ai/presentation/pages/ai_tool_page.dart';
import 'package:namma_chat/features/ai/presentation/pages/ai_tools_page.dart';
import 'package:namma_chat/features/ai/presentation/pages/voice_ai_page.dart';
import 'package:namma_chat/features/auth/presentation/cubit/change_password_cubit.dart';
import 'package:namma_chat/features/auth/presentation/pages/change_password_page.dart';
import 'package:namma_chat/features/auth/presentation/pages/login_page.dart';
import 'package:namma_chat/features/auth/presentation/pages/signup_page.dart';
import 'package:namma_chat/features/calls/presentation/pages/call_page.dart';
import 'package:namma_chat/features/calls/presentation/pages/incoming_call_page.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_editor_bloc.dart';
import 'package:namma_chat/features/canvas/presentation/pages/canvas_editor_page.dart';
import 'package:namma_chat/features/canvas/presentation/pages/canvas_history_page.dart';
import 'package:namma_chat/features/canvas/presentation/pages/canvas_templates_page.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_info_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/starred_messages_bloc.dart';
import 'package:namma_chat/features/chat/presentation/pages/chat_info_page.dart';
import 'package:namma_chat/features/chat/presentation/pages/create_group_page.dart';
import 'package:namma_chat/features/chat/presentation/pages/group_info_page.dart';
import 'package:namma_chat/features/chat/presentation/pages/reaction_stats_page.dart';
import 'package:namma_chat/features/notifications/presentation/pages/notifications_page.dart';
import 'package:namma_chat/features/chat/presentation/pages/starred_messages_page.dart';
import 'package:namma_chat/features/chat/presentation/pages/archived_chats_page.dart';
import 'package:namma_chat/features/chat/presentation/pages/chat_room_page.dart';
import 'package:namma_chat/features/contacts/presentation/pages/blocked_contacts_page.dart';
import 'package:namma_chat/features/contacts/presentation/pages/contacts_page.dart';
import 'package:namma_chat/features/home/presentation/pages/edit_profile_page.dart';
import 'package:namma_chat/features/settings/presentation/pages/appearance_page.dart';
import 'package:namma_chat/features/settings/presentation/pages/help_page.dart';
import 'package:namma_chat/features/settings/presentation/pages/notification_sound_page.dart';
import 'package:namma_chat/features/settings/presentation/pages/notifications_page.dart';
import 'package:namma_chat/features/settings/presentation/pages/privacy_page.dart';
import 'package:namma_chat/features/home/presentation/pages/main_shell.dart';
import 'package:namma_chat/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:namma_chat/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:namma_chat/features/puzzles/presentation/pages/create_puzzle_page.dart';
import 'package:namma_chat/features/puzzles/presentation/pages/puzzle_solver_page.dart';
import 'package:namma_chat/features/rooms/presentation/pages/avatar_editor_page.dart';
import 'package:namma_chat/features/rooms/presentation/pages/create_room_wizard_page.dart';
import 'package:namma_chat/features/rooms/presentation/pages/room_page.dart';
import 'package:namma_chat/features/rooms/presentation/pages/room_settings_page.dart';
import 'package:namma_chat/features/rooms/presentation/widgets/rooms_home_view.dart';
import 'package:namma_chat/features/secret/presentation/bloc/secret_space_bloc.dart';
import 'package:namma_chat/features/secret/presentation/cubit/secret_setup_cubit.dart';
import 'package:namma_chat/features/secret/presentation/pages/secret_space_setup_page.dart';
import 'package:namma_chat/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:namma_chat/features/splash/presentation/pages/splash_page.dart';
import 'package:namma_chat/features/storage/presentation/bloc/storage_bloc.dart';
import 'package:namma_chat/features/storage/presentation/pages/downloads_page.dart';
import 'package:namma_chat/features/storage/presentation/pages/storage_page.dart';
import 'package:namma_chat/features/stories/presentation/pages/all_stories_page.dart';
import 'package:namma_chat/features/stories/presentation/pages/story_viewer_page.dart';
import 'package:namma_chat/injection_container.dart';

class AppRoutes {
  AppRoutes._();
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signup = '/signup';
  static const home = '/home';
}

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<SplashCubit>()..start(),
          child: const SplashPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<OnboardingCubit>(),
          child: const OnboardingPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) =>
            _fade(state, const LoginPage()),
      ),
      GoRoute(
        path: AppRoutes.signup,
        pageBuilder: (context, state) =>
            _fade(state, const SignUpPage()),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const MainShell(),
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          // unread count when opening -> "N unread messages" line
          final unread = context.read<ChatListBloc>().state.byId(id)?.unreadCount ?? 0;
          return MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => sl<ChatRoomBloc>()
                  ..add(ChatRoomStarted(
                    id,
                    unreadCount: unread,
                    jumpToMessageId: state.uri.queryParameters['msg'], // from search / starred
                  )),
              ),
              BlocProvider(
                create: (_) =>
                    sl<SecretSpaceBloc>()..add(SecretSpaceInitialized(id)),
              ),
            ],
            child: ChatRoomPage(conversationId: id),
          );
        },
      ),
      GoRoute(
        path: '/chat/:id/info',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final isGroup = context.read<ChatListBloc>().state.byId(id)?.isGroup ?? false;
          return BlocProvider(
            create: (_) => sl<ChatInfoBloc>()..add(ChatInfoStarted(id)),
            child: isGroup
                ? GroupInfoPage(conversationId: id)
                : ChatInfoPage(conversationId: id),
          );
        },
      ),
      GoRoute(path: '/create-group', builder: (c, s) => const CreateGroupPage()),
      GoRoute(path: '/activity', builder: (c, s) => const ActivityPage()),
      GoRoute(
        path: '/starred',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<StarredMessagesBloc>()..add(const StarredStarted()),
          child: const StarredMessagesPage(),
        ),
      ),
      GoRoute(path: '/archived', builder: (c, s) => const ArchivedChatsPage()),
      GoRoute(path: '/contacts', builder: (c, s) => const ContactsPage()),
      GoRoute(path: '/blocked', builder: (c, s) => const BlockedContactsPage()),
      GoRoute(path: '/edit-profile', builder: (c, s) => const EditProfilePage()),
      GoRoute(
        path: '/change-password',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<ChangePasswordCubit>(),
          child: const ChangePasswordPage(),
        ),
      ),
      GoRoute(path: '/appearance', builder: (c, s) => const AppearancePage()),
      GoRoute(path: '/privacy', builder: (c, s) => const PrivacyPage()),
      GoRoute(
        path: '/secret-space',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<SecretSetupCubit>()..load(),
          child: const SecretSpaceSetupPage(),
        ),
      ),
      GoRoute(path: '/notifications', builder: (c, s) => const NotificationsPage()),
      GoRoute(
        path: '/notification-sound',
        builder: (c, s) => const NotificationSoundPage(),
      ),
      GoRoute(path: '/help', builder: (c, s) => const HelpPage()),
      GoRoute(
        path: '/storage',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<StorageBloc>()..add(const StorageStarted()),
          child: const StoragePage(),
        ),
      ),
      GoRoute(
        path: '/downloads',
        builder: (context, state) => BlocProvider(
          create: (_) => sl<StorageBloc>()..add(const StorageStarted()),
          child: const DownloadsPage(),
        ),
      ),
      GoRoute(path: '/stories', builder: (c, s) => const AllStoriesPage()),
      GoRoute(
        path: '/story/:authorId',
        builder: (context, state) => StoryViewerPage(
          authorId: state.pathParameters['authorId']!,
        ),
      ),
      GoRoute(path: '/ai-tools', builder: (c, s) => const AiToolsPage()),
      GoRoute(
        path: '/ai-tool/:tool',
        builder: (context, state) {
          final name = state.pathParameters['tool'];
          final tool = AiToolType.values.firstWhere(
            (t) => t.name == name,
            orElse: () => AiToolType.rewrite,
          );
          return BlocProvider(
            create: (_) => sl<AiToolsCubit>(),
            child: AiToolPage(tool: tool),
          );
        },
      ),
      GoRoute(path: '/voice-ai', builder: (c, s) => const VoiceAiPage()),
      GoRoute(
        path: '/call',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return CallPage(
            contactId: q['contactId'],
            name: q['name'] ?? 'Call',
            isVideo: q['video'] == '1',
            incoming: q['incoming'] == '1',
          );
        },
      ),
      GoRoute(
        path: '/incoming-call',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          return IncomingCallPage(
            contactId: q['contactId'],
            name: q['name'] ?? 'Caller',
            isVideo: q['video'] == '1',
          );
        },
      ),
      GoRoute(
        path: '/canvas/templates',
        builder: (_, __) => const CanvasTemplatesPage(),
      ),
      GoRoute(
        path: '/canvas/:id',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return BlocProvider(
            create: (_) =>
                sl<CanvasEditorBloc>()..add(CanvasEditorStarted(id)),
            child: CanvasEditorPage(boardId: id),
          );
        },
      ),
      GoRoute(
        path: '/canvas/:id/history',
        builder: (context, state) =>
            CanvasHistoryPage(boardId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/chat/:id/reaction-stats',
        builder: (context, state) => ReactionStatsPage(
          conversationId: state.pathParameters['id']!,
          isGroup: state.uri.queryParameters['group'] == '1',
        ),
      ),
      GoRoute(
        path: '/puzzle/create',
        builder: (context, state) => CreatePuzzlePage(
          chatId: state.uri.queryParameters['chatId'] ?? '',
          isGroup: state.uri.queryParameters['group'] == '1',
        ),
      ),
      GoRoute(
        path: '/puzzle/solve/:messageId',
        builder: (context, state) => PuzzleSolverPage(
          messageId: state.pathParameters['messageId']!,
          chatId: state.uri.queryParameters['chatId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/rooms/avatar',
        builder: (_, __) => const AvatarEditorPage(),
      ),
      GoRoute(
        path: '/rooms/create',
        builder: (_, __) => const CreateRoomWizardPage(),
      ),
      GoRoute(
        path: '/rooms/mine',
        builder: (_, __) => const YourRoomsGridPage(),
      ),
      GoRoute(
        path: '/rooms/:id',
        builder: (context, state) =>
            RoomPage(roomId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/rooms/:id/settings',
        builder: (context, state) =>
            RoomSettingsPage(roomId: state.pathParameters['id']!),
      ),
    ],
  );

  static CustomTransitionPage<void> _fade(GoRouterState state, Widget child) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondary, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
}
