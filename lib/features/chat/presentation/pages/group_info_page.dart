import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/app_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/settings_tiles.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_info_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/group_bloc.dart';
import 'package:namma_chat/features/chat/presentation/widgets/add_members_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/group_photo_picker.dart';
import 'package:namma_chat/features/chat/presentation/widgets/shared_media_section.dart';

/// Group info. Admins can edit the group and manage members;
/// other members see the same screen read-only.
class GroupInfoPage extends StatelessWidget {
  const GroupInfoPage({super.key, required this.conversationId});

  final String conversationId;

  Future<bool> _confirm(BuildContext context, String title, String message, String action) async {
    final ok = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _editInfo(BuildContext context, ConversationEntity c) async {
    final name = TextEditingController(text: c.name);
    final description = TextEditingController(text: c.description);
    final groupBloc = context.read<GroupBloc>();

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Group name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    final newName = name.text.trim();
    final newDescription = description.text.trim();
    name.dispose();
    description.dispose();

    if (save == true && newName.isNotEmpty) {
      groupBloc.add(GroupInfoUpdated(
        c.id,
        name: newName == c.name ? null : newName,
        description: newDescription == c.description ? null : newDescription,
      ));
    }
  }

  Future<void> _changePhoto(BuildContext context, ConversationEntity c) async {
    final path = await pickGroupPhoto(context);
    if (path != null && context.mounted) {
      context.read<GroupBloc>().add(GroupInfoUpdated(c.id, photoPath: path));
    }
  }

  /// Admin taps another member.
  void _memberActions(BuildContext context, ConversationEntity c, GroupMember m) {
    final groupBloc = context.read<GroupBloc>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: AppAvatar(name: m.name, size: 40),
              title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            const Divider(),
            ListTile(
              leading: Icon(m.isAdmin
                  ? Icons.remove_moderator_outlined
                  : Icons.admin_panel_settings_outlined),
              title: Text(m.isAdmin ? 'Remove as admin' : 'Make group admin'),
              onTap: () {
                Navigator.pop(sheetContext);
                groupBloc.add(GroupAdminChanged(c.id, m.id, isAdmin: !m.isAdmin));
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_remove_outlined, color: AppColors.error),
              title: Text('Remove ${m.name}',
                  style: const TextStyle(color: AppColors.error)),
              onTap: () async {
                Navigator.pop(sheetContext);
                if (await _confirm(context, 'Remove ${m.name}?',
                    '${m.name} will be removed from this group.', 'Remove')) {
                  groupBloc.add(GroupMemberRemoved(c.id, m.id));
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final listBloc = context.read<ChatListBloc>();

    return BlocListener<GroupBloc, GroupState>(
      listenWhen: (p, c) => c.errorMessage != null && p.errorMessage != c.errorMessage,
      listener: (context, state) =>
          AppSnackBar.show(context, state.errorMessage!, isError: true),
      child: DarkHeaderScaffold(
        title: 'Group info',
        showBack: true,
        body: BlocBuilder<ChatListBloc, ChatListState>(
          builder: (context, listState) {
            final c = listState.byId(conversationId);
            if (c == null) return const SizedBox.shrink();
            final admin = c.iAmAdmin && !c.hasLeft;

            // me first, then admins, then the rest A-Z
            final members = [...c.members]..sort((a, b) {
                if (a.isMe != b.isMe) return a.isMe ? -1 : 1;
                if (a.isAdmin != b.isAdmin) return a.isAdmin ? -1 : 1;
                return a.name.compareTo(b.name);
              });

            return ResponsiveCenter(
              maxWidth: 560,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Center(
                    child: GestureDetector(
                      onTap: admin ? () => _changePhoto(context, c) : null,
                      child: Stack(
                        children: [
                          AppAvatar(
                            name: c.name,
                            size: 112,
                            isGroup: c.photoPath == null,
                            imagePath: c.photoPath,
                          ),
                          if (admin)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.lavenderDark,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: context.palette.background, width: 3),
                                ),
                                child: const Icon(Icons.camera_alt_rounded,
                                    size: 18, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(c.name,
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(
                    c.hasLeft ? 'You left this group' : 'Group  |  ${c.members.length} members',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium
                        ?.copyWith(color: context.palette.textSecondary),
                  ),
                  const SizedBox(height: 18),

                  // description
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    decoration: BoxDecoration(
                      color: context.palette.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: context.palette.border.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Description',
                                  style: text.labelMedium
                                      ?.copyWith(color: context.palette.textSecondary)),
                              const SizedBox(height: 2),
                              Text(
                                c.description.isEmpty ? 'No description' : c.description,
                                style: text.bodyLarge,
                              ),
                            ],
                          ),
                        ),
                        if (admin)
                          IconButton(
                            tooltip: 'Edit group',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editInfo(context, c),
                          ),
                      ],
                    ),
                  ),
                  if (!admin && !c.hasLeft)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Only admins can edit this group.',
                          style: text.bodySmall
                              ?.copyWith(color: context.palette.textSecondary)),
                    ),

                  const SizedBox(height: 22),
                  Text('${c.members.length} members',
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (admin)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.lavender,
                        child: Icon(Icons.person_add_alt_1_rounded, color: AppColors.ink),
                      ),
                      title: const Text('Add members',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      onTap: () => showAddMembersSheet(context, c),
                    ),
                  for (final m in members)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: AppAvatar(name: m.name, size: 44),
                      title: Text(m.isMe ? 'You' : m.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: m.isAdmin
                          ? Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.lavenderLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text('Admin',
                                  style: text.labelSmall?.copyWith(
                                      color: AppColors.lavenderDark,
                                      fontWeight: FontWeight.w800)),
                            )
                          : null,
                      // admins can manage everyone except themselves
                      onTap: admin && !m.isMe ? () => _memberActions(context, c, m) : null,
                    ),

                  const SizedBox(height: 18),
                  Text('Shared in this group',
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  const SharedMediaSection(),
                  const SizedBox(height: 22),

                  SettingsTile(
                    icon: Icons.star_outline_rounded,
                    label: 'Starred messages',
                    onTap: () => context.push('/starred'),
                  ),
                  SettingsTile(
                    icon: Icons.emoji_emotions_outlined,
                    label: 'Reaction stats',
                    onTap: () =>
                        context.push('/chat/${c.id}/reaction-stats?group=1'),
                  ),
                  SwitchTile(
                    title: 'Mute notifications',
                    value: c.isMuted,
                    onChanged: (_) => listBloc.add(ChatMuteToggled(c.id)),
                  ),
                  const SizedBox(height: 6),
                  _DangerTile(
                    icon: Icons.cleaning_services_outlined,
                    label: 'Clear chat',
                    onTap: () async {
                      if (await _confirm(context, 'Clear this chat?',
                          'All messages will be removed.', 'Clear')) {
                        listBloc.add(ChatCleared(c.id));
                        if (context.mounted) {
                          context.read<ChatInfoBloc>().add(ChatInfoStarted(c.id));
                          AppSnackBar.show(context, 'Chat cleared');
                        }
                      }
                    },
                  ),
                  if (!c.hasLeft)
                    _DangerTile(
                      icon: Icons.exit_to_app_rounded,
                      label: 'Leave group',
                      onTap: () async {
                        if (await _confirm(context, 'Leave "${c.name}"?',
                            'You will not get new messages from this group.', 'Leave')) {
                          if (context.mounted) {
                            context.read<GroupBloc>().add(GroupLeft(c.id));
                          }
                        }
                      },
                    ),
                  _DangerTile(
                    icon: Icons.delete_outline_rounded,
                    label: 'Delete chat',
                    onTap: () async {
                      if (await _confirm(context, 'Delete "${c.name}"?',
                          'The chat and all its messages will be removed.', 'Delete')) {
                        listBloc.add(ChatDeleted(c.id));
                        if (context.mounted) context.go(AppRoutes.home);
                      }
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DangerTile extends StatelessWidget {
  const _DangerTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border.withValues(alpha: 0.45)),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(icon, color: AppColors.error),
        title: Text(label,
            style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
        onTap: onTap,
      ),
    );
  }
}
