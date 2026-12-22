import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/widgets/chat_actions_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/conversation_tile.dart';

class ArchivedChatsPage extends StatelessWidget {
  const ArchivedChatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DarkHeaderScaffold(
      title: 'Archived chats',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 720,
        child: BlocBuilder<ChatListBloc, ChatListState>(
          builder: (context, state) {
            final chats = state.archived;
            if (chats.isEmpty) {
              return const EmptyState(
                icon: Icons.archive_outlined,
                title: 'No archived chats',
                message: 'Long press a chat and choose Archive to hide it here.',
              );
            }
            return ListView.separated(
              itemCount: chats.length,
              separatorBuilder: (_, __) => const Divider(indent: 82, endIndent: 16),
              itemBuilder: (context, i) => ConversationTile(
                conversation: chats[i],
                onTap: () => openChat(context, chats[i].id),
                onLongPress: () => showConversationActions(context, chats[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}
