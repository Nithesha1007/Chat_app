import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/config/feature_flags.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/features/canvas/presentation/widgets/canvas_home_view.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/contacts/presentation/widgets/contact_tile.dart';

/// FAB on the Chats tab: Create sheet -> New chat, New group, New canvas, New room.
Future<void> showCreateSheet(BuildContext context) {
  final router = GoRouter.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Text(
                'Create',
                style: Theme.of(sheetCtx)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.lavender,
                child: Icon(Icons.chat_bubble_outline_rounded,
                    color: AppColors.ink),
              ),
              title: const Text('New chat',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(sheetCtx);
                showNewChatSheet(context);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.lavenderLight,
                child: Icon(Icons.group_add_rounded,
                    color: AppColors.lavenderDark),
              ),
              title: const Text('New group',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(sheetCtx);
                router.push('/create-group');
              },
            ),
            if (FeatureFlags.canvas)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.creamDark,
                  child: Icon(Icons.draw_outlined, color: AppColors.ink),
                ),
                title: const Text('New canvas',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  showCreateCanvasSheet(context);
                },
              ),
            if (FeatureFlags.rooms)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.creamDark,
                  child:
                      Icon(Icons.meeting_room_outlined, color: AppColors.ink),
                ),
                title: const Text('New room',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  router.push('/rooms/create');
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// FAB on the Chats tab: pick a contact and start chatting.
/// The navigation itself happens in MainShell (it listens to ContactsBloc).
Future<void> showNewChatSheet(BuildContext context) {
  final bloc = context.read<ContactsBloc>();
  final router = GoRouter.of(context);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.palette.surface,
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: BlocBuilder<ContactsBloc, ContactsState>(
        bloc: bloc,
        builder: (context, state) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Start a new chat',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.lavenderLight,
                child: Icon(Icons.people_outline_rounded,
                    color: AppColors.lavenderDark),
              ),
              title: const Text('Contacts',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(sheetContext);
                router.push('/contacts');
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.lavender,
                child: Icon(Icons.group_add_rounded, color: AppColors.ink),
              ),
              title: const Text('New group', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(sheetContext);
                router.push('/create-group');
              },
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: state.contacts.length,
                itemBuilder: (context, i) => ContactTile(
                  contact: state.contacts[i],
                  onTap: () {
                    Navigator.pop(sheetContext);
                    bloc.add(ContactChatRequested(state.contacts[i]));
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
