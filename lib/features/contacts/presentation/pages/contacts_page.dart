import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/services/invite_service.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/contacts/presentation/widgets/contact_sheets.dart';
import 'package:namma_chat/features/contacts/presentation/widgets/contact_tile.dart';

class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ContactsBloc>();

    return DarkHeaderScaffold(
      title: 'Contacts',
      showBack: true,
      actions: [
        DarkHeaderButton(
          tooltip: 'Add contact',
          icon: Icons.person_add_alt_1_rounded,
          onPressed: () => showAddContactSheet(
            context,
            onSubmit: (name, email) =>
                bloc.add(ContactAdded(name: name, email: email)),
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.cream.withValues(alpha: 0.10),
          ),
          child: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded,
                color: AppColors.cream, size: 22),
            onSelected: (value) {
              if (value == 'blocked') context.push('/blocked');
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'blocked', child: Text('Blocked contacts')),
            ],
          ),
        ),
      ],
      body: MultiBlocListener(
        listeners: [
          BlocListener<ContactsBloc, ContactsState>(
            listenWhen: (p, c) =>
                c.errorMessage != null && p.errorMessage != c.errorMessage,
            listener: (context, state) =>
                AppSnackBar.show(context, state.errorMessage!, isError: true),
          ),
          BlocListener<ContactsBloc, ContactsState>(
            listenWhen: (p, c) => p.chatRefreshTick != c.chatRefreshTick,
            listener: (context, _) =>
                context.read<ChatListBloc>().add(const ChatListRefreshed()),
          ),
        ],
        child: ResponsiveCenter(
          maxWidth: 720,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  onChanged: (v) => bloc.add(ContactsSearchChanged(v)),
                  decoration: const InputDecoration(
                    hintText: 'Search contacts',
                    prefixIcon: Icon(Icons.search_rounded),
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              Expanded(
                child: BlocBuilder<ContactsBloc, ContactsState>(
                  builder: (context, state) {
                    if (state.status == ContactsStatus.loading) {
                      return const Center(child: CircularProgressIndicator.adaptive());
                    }
                    final contacts = state.visible;
                    if (contacts.isEmpty) {
                      return const EmptyState(
                        icon: Icons.people_alt_rounded,
                        title: 'No contacts found',
                        message: 'Try another name or add a new contact.',
                      );
                    }
                    return _ContactList(contacts: contacts, bloc: bloc);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A-Z sections: a small letter header above each group.
class _ContactList extends StatelessWidget {
  const _ContactList({required this.contacts, required this.bloc});

  final List<ContactEntity> contacts;
  final ContactsBloc bloc;

  @override
  Widget build(BuildContext context) {
    final rows = <Object>[]; // String = header, ContactEntity = tile
    String? last;
    for (final c in contacts) {
      final letter = c.name.isEmpty ? '#' : c.name[0].toUpperCase();
      if (letter != last) {
        rows.add(letter);
        last = letter;
      }
      rows.add(c);
    }

    final blockedContactIds = context
        .watch<ChatListBloc>()
        .state
        .conversations
        .where((c) => !c.isGroup && c.isBlocked && c.contactId != null)
        .map((c) => c.contactId!)
        .toSet();

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: rows.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return ListTile(
            onTap: () => InviteService.shareInvite(context),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: const CircleAvatar(
              radius: 23,
              backgroundColor: AppColors.lavenderLight,
              child: Icon(Icons.share_rounded, color: AppColors.lavenderDark),
            ),
            title: Text(
              'Invite friends',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Share Namma Chat with your friends'),
          );
        }
        final row = rows[i - 1];
        if (row is String) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
            child: Text(
              row,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppColors.lavenderDark,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          );
        }
        final contact = row as ContactEntity;
        final isBlocked = blockedContactIds.contains(contact.id);
        return ContactTile(
          contact: contact,
          isBlocked: isBlocked,
          onTap: () => showContactDetails(
            context,
            contact: contact,
            isBlocked: isBlocked,
            onMessage: () => bloc.add(ContactChatRequested(contact)),
            onEdit: () => showEditContactSheet(
              context,
              contact: contact,
              onSubmit: (name, email, about) => bloc.add(ContactUpdated(
                id: contact.id,
                name: name,
                email: email,
                about: about,
              )),
            ),
            onToggleBlock: () => bloc.add(
              ContactBlockToggled(contact: contact, block: !isBlocked),
            ),
            onDelete: () => bloc.add(ContactDeleted(contact.id)),
          ),
        );
      },
    );
  }
}
