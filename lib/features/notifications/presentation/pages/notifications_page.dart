import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/notifications/domain/entities/app_notification.dart';
import 'package:namma_chat/features/notifications/presentation/bloc/notifications_bloc.dart';

/// Bell icon on the Chats tab -> "new activity" list.
class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  IconData _icon(NotificationType t) => switch (t) {
        NotificationType.message => Icons.chat_bubble_rounded,
        NotificationType.mention => Icons.alternate_email_rounded,
        NotificationType.group => Icons.groups_rounded,
        NotificationType.system => Icons.notifications_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<NotificationsBloc>();
    final text = Theme.of(context).textTheme;

    return DarkHeaderScaffold(
      title: 'Notifications',
      showBack: true,
      actions: [
        BlocBuilder<NotificationsBloc, NotificationsState>(
          builder: (context, state) => state.items.isEmpty
              ? const SizedBox.shrink()
              : Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.cream.withValues(alpha: 0.10),
                  ),
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded,
                        color: AppColors.cream, size: 22),
                    onSelected: (v) => bloc.add(v == 'read'
                        ? const NotificationsAllRead()
                        : const NotificationsCleared()),
                    itemBuilder: (_) => [
                      if (state.unreadCount > 0)
                        const PopupMenuItem(
                            value: 'read', child: Text('Mark all as read')),
                      const PopupMenuItem(
                          value: 'clear', child: Text('Clear all')),
                    ],
                  ),
                ),
        ),
      ],
      body: ResponsiveCenter(
        maxWidth: 720,
        child: BlocBuilder<NotificationsBloc, NotificationsState>(
          builder: (context, state) {
            if (state.loading) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }
            if (state.items.isEmpty) {
              return const EmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'No notifications',
                message: 'New messages, mentions and group updates will show up here.',
              );
            }

            // day headers: Today / Yesterday / date
            final rows = <Object>[];
            String? lastDay;
            for (final n in state.items) {
              final day = DateFormatter.dayLabel(n.time);
              if (day != lastDay) {
                rows.add(day);
                lastDay = day;
              }
              rows.add(n);
            }

            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final row = rows[i];
                if (row is String) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                    child: Text(row,
                        style: text.labelLarge?.copyWith(
                            color: AppColors.lavenderDark, fontWeight: FontWeight.w800)),
                  );
                }
                final n = row as AppNotification;
                return Dismissible(
                  key: ValueKey('notif_${n.id}'),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => bloc.add(NotificationDeleted(n.id)),
                  background: Container(
                    color: AppColors.error.withValues(alpha: 0.15),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                  ),
                  child: ListTile(
                    tileColor: n.isRead
                        ? null
                        : (Theme.of(context).brightness == Brightness.dark
                            ? context.palette.surfaceAlt.withValues(alpha: 0.7)
                            : AppColors.lavenderLight.withValues(alpha: 0.5)),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.lavender,
                      child: Icon(_icon(n.type), color: AppColors.ink, size: 20),
                    ),
                    title: Text(n.title,
                        style: TextStyle(
                            fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w800)),
                    subtitle: Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Text(DateFormatter.clock(n.time),
                        style: text.labelSmall?.copyWith(color: context.palette.textSecondary)),
                    onTap: () {
                      bloc.add(NotificationRead(n.id));
                      if (n.conversationId != null) {
                        openChat(context, n.conversationId!);
                      }
                    },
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
