import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';

/// Long-press menu for a chat: Pin, Mark as read, Archive, Delete.
Future<void> showConversationActions(BuildContext context, ConversationEntity c) {
  final bloc = context.read<ChatListBloc>();

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: AppAvatar(name: c.name, size: 40, isGroup: c.isGroup),
            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          const Divider(),
          ListTile(
            leading: Icon(c.isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded),
            title: Text(c.isPinned ? 'Unpin chat' : 'Pin chat'),
            onTap: () {
              Navigator.pop(sheetContext);
              bloc.add(ChatPinToggled(c.id));
            },
          ),
          if (c.unreadCount > 0)
            ListTile(
              leading: const Icon(Icons.mark_chat_read_outlined),
              title: const Text('Mark as read'),
              onTap: () {
                Navigator.pop(sheetContext);
                bloc.add(ChatMarkedRead(c.id));
              },
            ),
          ListTile(
            leading: Icon(c.isArchived ? Icons.unarchive_outlined : Icons.archive_outlined),
            title: Text(c.isArchived ? 'Unarchive chat' : 'Archive chat'),
            onTap: () {
              Navigator.pop(sheetContext);
              bloc.add(ChatArchiveToggled(c.id));
              // Undo = toggle again.
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                  content: Text(c.isArchived ? 'Chat unarchived' : 'Chat archived'),
                  action: SnackBarAction(
                    label: 'Undo',
                    textColor: AppColors.lavender,
                    onPressed: () => bloc.add(ChatArchiveToggled(c.id)),
                  ),
                ));
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            title: const Text('Delete chat', style: TextStyle(color: AppColors.error)),
            onTap: () async {
              Navigator.pop(sheetContext);
              final ok = await showAdaptiveDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog.adaptive(
                  title: Text('Delete chat with ${c.name}?'),
                  content: const Text('All messages in this chat will be removed.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel')),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete')),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                bloc.add(ChatDeleted(c.id));
                AppSnackBar.show(context, 'Chat deleted');
              }
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
