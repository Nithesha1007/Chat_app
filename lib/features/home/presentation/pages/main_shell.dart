import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/app_router.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/widgets/adaptive_scaffold.dart';
import 'package:namma_chat/features/ai/presentation/bloc/ai_bloc.dart';
import 'package:namma_chat/features/ai/presentation/pages/ai_assistant_page.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:namma_chat/features/calls/presentation/bloc/calls_bloc.dart';
import 'package:namma_chat/features/calls/presentation/pages/calls_page.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/group_bloc.dart';
import 'package:namma_chat/features/chat/presentation/cubit/selected_chat_cubit.dart';
import 'package:namma_chat/features/chat/presentation/pages/chats_page.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/home/presentation/pages/profile_page.dart';
import 'package:namma_chat/features/spaces/presentation/pages/spaces_page.dart';
import 'package:namma_chat/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:namma_chat/features/stories/presentation/bloc/stories_bloc.dart';
import 'package:namma_chat/injection_container.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  /// [unread] = number on the Chats tab
  static List<NavDestination> _destinations(int unread) => [
    NavDestination(
      label: 'Chats',
      icon: Icons.chat_bubble_outline_rounded,
      selectedIcon: Icons.chat_bubble_rounded,
      badge: unread,
    ),
    const NavDestination(
      label: 'Spaces',
      icon: Icons.workspaces_outline,
      selectedIcon: Icons.workspaces_rounded,
    ),
    const NavDestination(
      label: 'AI',
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome_rounded,
    ),
    const NavDestination(
      label: 'Calls',
      icon: Icons.call_outlined,
      selectedIcon: Icons.call_rounded,
    ),
    const NavDestination(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Load data once the home screen opens.
    context.read<ChatListBloc>().add(const ChatListStarted());
    context.read<ContactsBloc>().add(const ContactsStarted());
    context.read<NotificationsBloc>().add(const NotificationsStarted());
    context.read<StoriesBloc>().add(const StoriesStarted());
    context.read<CallsBloc>().add(const CallsStarted());
    context.read<AppLockCubit>().lockOnColdStart(context.read<SettingsCubit>().state);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AiBloc>(
      create: (_) => sl<AiBloc>(),
      child: MultiBlocListener(
        listeners: [
          // Logout / Delete account -> back to login
          BlocListener<AuthBloc, AuthState>(
            listenWhen: (p, c) => c is AuthUnauthenticated,
            listener: (context, state) {
              if (state is AuthUnauthenticated && state.accountDeleted) {
                context.read<SettingsCubit>().load();
                context.read<AppLockCubit>().unlock();
              }
              context.go(AppRoutes.login);
            },
          ),
          // group created / edited / members changed -> reload the chat list
          BlocListener<GroupBloc, GroupState>(
            listenWhen: (p, c) => p.tick != c.tick,
            listener: (context, state) =>
                context.read<ChatListBloc>().add(const ChatListRefreshed()),
          ),
          // Contact -> "Send message" or FAB new chat -> open the chat room
          BlocListener<ContactsBloc, ContactsState>(
            listenWhen: (p, c) =>
                c.startedConversationId != null &&
                p.startedConversationId != c.startedConversationId,
            listener: (context, state) {
              final id = state.startedConversationId!;
              context.read<ChatListBloc>().add(const ChatListRefreshed());
              context.read<ContactsBloc>().add(const ContactChatOpened());
              openChat(context, id);
            },
          ),
          BlocListener<SelectedChatCubit, SelectedChatState>(
            listenWhen: (p, c) =>
                c.conversationId != null && p.conversationId != c.conversationId,
            listener: (context, _) {
              if (_index != 0) setState(() => _index = 0);
            },
          ),
        ],
        child: BlocBuilder<ChatListBloc, ChatListState>(
          buildWhen: (p, c) => p.unreadTotal != c.unreadTotal,
          builder: (context, chats) => AdaptiveScaffold(
            destinations: _destinations(chats.unreadTotal),
            selectedIndex: _index,
            onSelected: (i) => setState(() => _index = i),
            body: IndexedStack(
              index: _index,
              children: [
                const ChatsPage(),
                SpacesPage(onOpenProfile: () => setState(() => _index = 4)),
                const AiAssistantPage(),
                const CallsPage(),
                const ProfilePage(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
