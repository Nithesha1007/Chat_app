import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';

class BlockedContactsPage extends StatelessWidget {
  const BlockedContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DarkHeaderScaffold(
      title: 'Blocked contacts',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 720,
        child: BlocBuilder<ChatListBloc, ChatListState>(
          builder: (context, state) {
            final blocked = state.conversations
                .where((c) => c.isBlocked && !c.isGroup)
                .toList();
            if (blocked.isEmpty) {
              return const EmptyState(
                icon: Icons.block_rounded,
                title: 'No blocked contacts',
                message: 'Contacts you block will appear here.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: blocked.length,
              separatorBuilder: (_, __) => const Divider(indent: 78, endIndent: 16),
              itemBuilder: (context, i) {
                final chat = blocked[i];
                return ListTile(
                  leading: AppAvatar(name: chat.name, size: 46, imagePath: chat.photoPath),
                  title: Text(
                    chat.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  trailing: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () =>
                        context.read<ChatListBloc>().add(ChatBlockToggled(chat.id)),
                    child: const Text('Unblock'),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
