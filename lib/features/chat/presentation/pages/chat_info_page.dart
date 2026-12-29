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
import 'package:namma_chat/features/chat/presentation/bloc/chat_info_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/widgets/shared_media_section.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';

class ChatInfoPage extends StatefulWidget {
  const ChatInfoPage({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ChatInfoPage> createState() => _ChatInfoPageState();
}

class _ChatInfoPageState extends State<ChatInfoPage> {
  Future<bool> _confirm(String title, String message, String action) async {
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

  Future<void> _report(String name) async {
    const reasons = ['Spam', 'Harassment', 'Fake account', 'Something else'];
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Report $name'),
        children: [
          for (final r in reasons)
            SimpleDialogOption(onPressed: () => Navigator.pop(ctx, r), child: Text(r)),
        ],
      ),
    );
    if (picked != null && mounted) {
      AppSnackBar.show(context, 'Reported for "$picked". Thank you.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.conversationId;
    final text = Theme.of(context).textTheme;
    final listBloc = context.read<ChatListBloc>();

    return DarkHeaderScaffold(
      title: 'Chat info',
      showBack: true,
      body: BlocBuilder<ChatListBloc, ChatListState>(
        builder: (context, listState) {
          final c = listState.byId(id);
          if (c == null) return const SizedBox.shrink();

          final contact = context
              .read<ContactsBloc>()
              .state
              .contacts
              .where((x) => x.id == c.contactId)
              .firstOrNull;

          return ResponsiveCenter(
            maxWidth: 560,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(child: AppAvatar(name: c.name, size: 104, isGroup: c.isGroup)),
                const SizedBox(height: 14),
                Text(c.name,
                    textAlign: TextAlign.center,
                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  c.isOnline ? 'online' : 'last seen recently',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                      color: c.isOnline
                          ? AppColors.lavenderDark
                          : context.palette.textSecondary),
                ),
                if (contact != null) ...[
                  const SizedBox(height: 18),
                  _InfoCard(label: 'About', value: contact.about),
                  _InfoCard(label: 'Email', value: contact.email),
                ],
                if (!c.isGroup && !c.isBlocked) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: const Text('Audio'),
                          onPressed: () {
                            final uri = Uri(
                              path: '/call',
                              queryParameters: {
                                if (c.contactId != null)
                                  'contactId': c.contactId!,
                                'name': c.name,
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
                            final uri = Uri(
                              path: '/call',
                              queryParameters: {
                                if (c.contactId != null)
                                  'contactId': c.contactId!,
                                'name': c.name,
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
                ],
                const SizedBox(height: 22),
                Text('Shared in this chat',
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
                  onTap: () => context.push('/chat/${c.id}/reaction-stats'),
                ),
                SwitchTile(
                  title: 'Mute notifications',
                  value: c.isMuted,
                  onChanged: (_) => listBloc.add(ChatMuteToggled(c.id)),
                ),
                const SizedBox(height: 6),
                if (!c.isGroup) ...[
                  _DangerTile(
                    icon: c.isBlocked ? Icons.lock_open_rounded : Icons.block_rounded,
                    label: c.isBlocked ? 'Unblock ${c.name}' : 'Block ${c.name}',
                    onTap: () async {
                      if (c.isBlocked ||
                          await _confirm('Block ${c.name}?',
                              'They will not be able to message you in this app.', 'Block')) {
                        listBloc.add(ChatBlockToggled(c.id));
                      }
                    },
                  ),
                  _DangerTile(
                    icon: Icons.flag_outlined,
                    label: 'Report ${c.name}',
                    onTap: () => _report(c.name),
                  ),
                ],
                _DangerTile(
                  icon: Icons.cleaning_services_outlined,
                  label: 'Clear chat',
                  onTap: () async {
                    if (await _confirm('Clear this chat?',
                        'All messages will be removed. The chat stays in your list.', 'Clear')) {
                      listBloc.add(ChatCleared(c.id));
                      if (context.mounted) {
                        context.read<ChatInfoBloc>().add(ChatInfoStarted(c.id));
                        AppSnackBar.show(context, 'Chat cleared');
                      }
                    }
                  },
                ),
                _DangerTile(
                  icon: Icons.delete_outline_rounded,
                  label: 'Delete chat',
                  onTap: () async {
                    if (await _confirm('Delete chat with ${c.name}?',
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
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.labelMedium?.copyWith(color: palette.textSecondary)),
          const SizedBox(height: 2),
          Text(value, style: text.bodyLarge),
        ],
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
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border.withValues(alpha: 0.45)),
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
