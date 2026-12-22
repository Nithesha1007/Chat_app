import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/presentation/bloc/group_bloc.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';

/// Admin only: choose contacts that are not in the group yet.
Future<void> showAddMembersSheet(BuildContext context, ConversationEntity group) {
  final groupBloc = context.read<GroupBloc>();
  final inGroup = group.members.map((m) => m.id).toSet();
  final candidates = context
      .read<ContactsBloc>()
      .state
      .contacts
      .where((c) => !inGroup.contains(c.id))
      .toList();
  final selected = <String>{};

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setState) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text('Add members',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800)),
            ),
            if (candidates.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('All your contacts are already in this group.'),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: candidates.length,
                  itemBuilder: (context, i) {
                    final c = candidates[i];
                    return CheckboxListTile(
                      value: selected.contains(c.id),
                      activeColor: AppColors.lavenderDark,
                      onChanged: (v) => setState(() {
                        v == true ? selected.add(c.id) : selected.remove(c.id);
                      }),
                      secondary: AppAvatar(name: c.name, size: 42),
                      title: Text(c.name),
                    );
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: AppButton(
                label: selected.isEmpty ? 'Add' : 'Add (${selected.length})',
                onPressed: selected.isEmpty
                    ? null
                    : () {
                        Navigator.pop(sheetContext);
                        groupBloc.add(GroupMembersAdded(group.id, [
                          for (final c in candidates)
                            if (selected.contains(c.id)) GroupMember(id: c.id, name: c.name),
                        ]));
                      },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
