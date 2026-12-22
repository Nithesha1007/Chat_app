import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/app_text_field.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/presentation/bloc/group_bloc.dart';
import 'package:namma_chat/features/chat/presentation/widgets/group_photo_picker.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';

/// Step 1: pick members.  Step 2: group name, photo, description.
class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final Set<String> _selected = {};
  String? _photoPath;
  int _step = 0;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _create(List<ContactEntity> all) {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<GroupBloc>().add(GroupCreated(
          name: _name.text.trim(),
          description: _description.text.trim(),
          photoPath: _photoPath,
          members: [
            for (final c in all)
              if (_selected.contains(c.id)) GroupMember(id: c.id, name: c.name),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    final contacts = context.watch<ContactsBloc>().state.contacts;

    return BlocListener<GroupBloc, GroupState>(
      listenWhen: (p, c) =>
          (c.createdId != null && p.createdId != c.createdId) ||
          (c.errorMessage != null && p.errorMessage != c.errorMessage),
      listener: (context, state) {
        if (state.errorMessage != null) {
          AppSnackBar.show(context, state.errorMessage!, isError: true);
        } else if (state.createdId != null) {
          // replace this page with the new group chat
          openChat(context, state.createdId!, replace: true);
        }
      },
      child: DarkHeaderScaffold(
        leading: DarkHeaderBackButton(
          onPressed: () =>
              _step == 1 ? setState(() => _step = 0) : context.pop(),
        ),
        title: _step == 0 ? 'Add members' : 'New group',
        subtitle:
            _step == 0 ? '${_selected.length} selected' : 'Name and photo',
        floatingActionButton: _step == 0 && _selected.isNotEmpty
            ? FloatingActionButton.extended(
                onPressed: () => setState(() => _step = 1),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Next'),
              )
            : null,
        body: ResponsiveCenter(
          maxWidth: 560,
          child: _step == 0 ? _membersStep(contacts) : _detailsStep(contacts),
        ),
      ),
    );
  }

  Widget _membersStep(List<ContactEntity> contacts) {
    return Column(
      children: [
        if (_selected.isNotEmpty)
          SizedBox(
            height: 62,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              children: [
                for (final c in contacts.where((c) => _selected.contains(c.id)))
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      label: Text(c.name.split(' ').first),
                      avatar: AppAvatar(name: c.name, size: 24),
                      onDeleted: () => setState(() => _selected.remove(c.id)),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 96),
            itemCount: contacts.length,
            itemBuilder: (context, i) {
              final c = contacts[i];
              return CheckboxListTile(
                value: _selected.contains(c.id),
                activeColor: AppColors.lavenderDark,
                onChanged: (v) => setState(() {
                  v == true ? _selected.add(c.id) : _selected.remove(c.id);
                }),
                secondary: AppAvatar(name: c.name, size: 44, isOnline: c.isOnline),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(c.about, maxLines: 1, overflow: TextOverflow.ellipsis),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _detailsStep(List<ContactEntity> contacts) {
    final text = Theme.of(context).textTheme;
    final members = contacts.where((c) => _selected.contains(c.id)).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            GestureDetector(
              onTap: () async {
                final path = await pickGroupPhoto(context);
                if (path != null) setState(() => _photoPath = path);
              },
              child: Stack(
                children: [
                  AppAvatar(
                    name: _name.text.isEmpty ? 'G' : _name.text,
                    size: 104,
                    isGroup: _photoPath == null,
                    imagePath: _photoPath,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.lavenderDark,
                        shape: BoxShape.circle,
                        border: Border.all(color: context.palette.background, width: 3),
                      ),
                      child: const Icon(Icons.camera_alt_rounded, size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            AppTextField(
              controller: _name,
              label: 'Group name',
              icon: Icons.groups_rounded,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Please enter a group name' : null,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _description,
              label: 'Description (optional)',
              icon: Icons.info_outline_rounded,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 22),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Members: ${members.length + 1}',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  const Chip(label: Text('You (admin)')),
                  for (final c in members) Chip(label: Text(c.name)),
                ],
              ),
            ),
            const SizedBox(height: 28),
            BlocBuilder<GroupBloc, GroupState>(
              buildWhen: (p, c) => p.busy != c.busy,
              builder: (context, state) => AppButton(
                label: 'Create group',
                isLoading: state.busy,
                onPressed: () => _create(contacts),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
