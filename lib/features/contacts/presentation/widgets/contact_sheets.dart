import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/validators.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_text_field.dart';
import 'package:namma_chat/features/contacts/domain/entities/contact_entity.dart';

/// Bottom sheet that shows a contact with actions.
Future<void> showContactDetails(
  BuildContext context, {
  required ContactEntity contact,
  required bool isBlocked,
  required VoidCallback onMessage,
  required VoidCallback onEdit,
  required VoidCallback onToggleBlock,
  required VoidCallback onDelete,
}) {
  final text = Theme.of(context).textTheme;
  final palette = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: palette.surface,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppAvatar(name: contact.name, size: 84, isOnline: contact.isOnline),
            const SizedBox(height: 14),
            Text(contact.name,
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(contact.email,
                style: text.bodyMedium?.copyWith(color: palette.textSecondary)),
            if (contact.about.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(contact.about, textAlign: TextAlign.center, style: text.bodyLarge),
            ],
            const SizedBox(height: 22),
            AppButton(
              label: 'Send message',
              icon: Icons.chat_bubble_rounded,
              onPressed: () {
                Navigator.pop(sheetContext);
                onMessage();
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text('Audio'),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      final uri = Uri(
                        path: '/call',
                        queryParameters: {
                          'contactId': contact.id,
                          'name': contact.name,
                          'video': '0',
                          'incoming': '0',
                        },
                      );
                      context.push(uri.toString());
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.videocam_rounded, size: 18),
                    label: const Text('Video'),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      final uri = Uri(
                        path: '/call',
                        queryParameters: {
                          'contactId': contact.id,
                          'name': contact.name,
                          'video': '1',
                          'incoming': '0',
                        },
                      );
                      context.push(uri.toString());
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      onEdit();
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: Icon(
                      isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                      size: 18,
                    ),
                    label: Text(isBlocked ? 'Unblock' : 'Block'),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      onToggleBlock();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              label: const Text(
                'Delete contact',
                style: TextStyle(color: AppColors.error),
              ),
              onPressed: () async {
                final confirmed = await showAdaptiveDialog<bool>(
                  context: sheetContext,
                  builder: (ctx) => AlertDialog.adaptive(
                    title: const Text('Delete contact?'),
                    content: Text(
                      'Remove ${contact.name} from your contacts? Existing chats will be kept.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete', style: TextStyle(color: AppColors.error)),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && sheetContext.mounted) {
                  Navigator.pop(sheetContext);
                  onDelete();
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Bottom sheet with a small form to edit an existing contact.
Future<void> showEditContactSheet(
  BuildContext context, {
  required ContactEntity contact,
  required void Function(String name, String email, String about) onSubmit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetContext) => _EditContactForm(
      contact: contact,
      onSubmit: (name, email, about) {
        Navigator.pop(sheetContext);
        onSubmit(name, email, about);
      },
    ),
  );
}

class _EditContactForm extends StatefulWidget {
  const _EditContactForm({required this.contact, required this.onSubmit});
  final ContactEntity contact;
  final void Function(String name, String email, String about) onSubmit;

  @override
  State<_EditContactForm> createState() => _EditContactFormState();
}

class _EditContactFormState extends State<_EditContactForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _about;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.contact.name);
    _email = TextEditingController(text: widget.contact.email);
    _about = TextEditingController(text: widget.contact.about);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _about.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit(_name.text.trim(), _email.text.trim(), _about.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit contact',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            AppTextField(
              controller: _name,
              label: 'Name',
              icon: Icons.person_outline_rounded,
              validator: Validators.name,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _email,
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _about,
              label: 'About',
              icon: Icons.info_outline_rounded,
              textInputAction: TextInputAction.done,
              onSubmitted: _submit,
            ),
            const SizedBox(height: 20),
            AppButton(label: 'Save changes', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet with a small form to add a new contact.
Future<void> showAddContactSheet(
  BuildContext context, {
  required void Function(String name, String email) onSubmit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetContext) => _AddContactForm(
      onSubmit: (name, email) {
        Navigator.pop(sheetContext);
        onSubmit(name, email);
      },
    ),
  );
}

class _AddContactForm extends StatefulWidget {
  const _AddContactForm({required this.onSubmit});
  final void Function(String name, String email) onSubmit;

  @override
  State<_AddContactForm> createState() => _AddContactFormState();
}

class _AddContactFormState extends State<_AddContactForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    widget.onSubmit(_name.text.trim(), _email.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // moves the form above the keyboard
      padding: EdgeInsets.fromLTRB(
        24, 0, 24, MediaQuery.viewInsetsOf(context).bottom + 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add contact',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            AppTextField(
              controller: _name,
              label: 'Name',
              icon: Icons.person_outline_rounded,
              validator: Validators.name,
            ),
            const SizedBox(height: 14),
            AppTextField(
              controller: _email,
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
              textInputAction: TextInputAction.done,
              onSubmitted: _submit,
            ),
            const SizedBox(height: 20),
            AppButton(label: 'Save contact', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
