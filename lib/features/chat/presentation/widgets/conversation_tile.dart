import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';

class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    this.onTap,
    this.onLongPress,
    this.selected = false,
  });

  final ConversationEntity conversation;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final c = conversation;
    final hasUnread = c.unreadCount > 0;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        color: selected
            ? AppColors.lavender.withValues(alpha: 0.14)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            AppAvatar(
              name: c.name,
              size: 52,
              isOnline: c.isOnline,
              isGroup: c.isGroup,
              imagePath: c.photoPath,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormatter.chatTime(c.lastMessageTime),
                        style: text.bodySmall?.copyWith(
                          fontSize: 12,
                          color: hasUnread
                              ? AppColors.lavenderDark
                              : palette.textSecondary,
                          fontWeight:
                              hasUnread ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          c.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium?.copyWith(
                            fontSize: 13,
                            color: hasUnread
                                ? palette.textPrimary
                                : palette.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (hasUnread)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          constraints: const BoxConstraints(minWidth: 22),
                          decoration: BoxDecoration(
                            color: AppColors.lavender,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${c.unreadCount}',
                            textAlign: TextAlign.center,
                            style: text.labelSmall?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else if (c.isMuted)
                        Icon(Icons.volume_off_rounded,
                            size: 16, color: palette.textSecondary)
                      else if (c.isPinned)
                        const Icon(Icons.push_pin_rounded,
                            size: 16, color: AppColors.tanDark)
                      else if (c.lastMessage != 'No messages yet')
                        const Icon(Icons.done_all_rounded,
                            size: 16, color: AppColors.lavenderDark),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
