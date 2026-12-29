import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/router/app_router.dart';
import 'package:namma_chat/core/theme/app_theme.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:namma_chat/features/calls/presentation/bloc/calls_bloc.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/group_bloc.dart';
import 'package:namma_chat/features/chat/presentation/cubit/selected_chat_cubit.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:namma_chat/features/settings/presentation/widgets/app_lock_gate.dart';
import 'package:namma_chat/features/stories/presentation/bloc/stories_bloc.dart';
import 'package:namma_chat/injection_container.dart';

class NammaChatApp extends StatelessWidget {
  const NammaChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    // These blocs live for the whole app, so every screen can reach them.
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(create: (_) => sl<AuthBloc>()),
        BlocProvider<ChatListBloc>(create: (_) => sl<ChatListBloc>()),
        BlocProvider<ContactsBloc>(create: (_) => sl<ContactsBloc>()),
        BlocProvider<GroupBloc>(create: (_) => sl<GroupBloc>()),
        BlocProvider<NotificationsBloc>(create: (_) => sl<NotificationsBloc>()),
        BlocProvider<StoriesBloc>(create: (_) => sl<StoriesBloc>()),
        BlocProvider<CallsBloc>(create: (_) => sl<CallsBloc>()),
        BlocProvider<CanvasListBloc>(
            create: (_) => sl<CanvasListBloc>()..add(const CanvasListStarted())),
        BlocProvider<SelectedChatCubit>(create: (_) => sl<SelectedChatCubit>()),
        BlocProvider<SettingsCubit>(create: (_) => sl<SettingsCubit>()..load()),
        BlocProvider<AppLockCubit>.value(value: sl<AppLockCubit>()),
      ],
      child: BlocBuilder<SettingsCubit, SettingsEntity>(
        buildWhen: (p, c) => p.themeMode != c.themeMode,
        builder: (context, settings) => MaterialApp.router(
          title: 'Namma Chat',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: switch (settings.themeMode) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          },
          routerConfig: AppRouter.router,
          // Font size setting is applied to the whole app here.
          builder: (context, child) => BlocBuilder<SettingsCubit, SettingsEntity>(
            buildWhen: (p, c) => p.fontScale != c.fontScale,
            builder: (context, s) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(s.fontScale),
              ),
              child: AppLockGate(child: child ?? const SizedBox.shrink()),
            ),
          ),
        ),
      ),
    );
  }
}
