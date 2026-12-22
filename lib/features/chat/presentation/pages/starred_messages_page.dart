import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/chat/presentation/bloc/starred_messages_bloc.dart';

class StarredMessagesPage extends StatelessWidget {
  const StarredMessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return DarkHeaderScaffold(
      title: 'Starred messages',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 720,
        child: BlocBuilder<StarredMessagesBloc, StarredState>(
          builder: (context, state) {
            if (state.loading) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }
            if (state.items.isEmpty) {
              return const EmptyState(
                icon: Icons.star_outline_rounded,
                title: 'No starred messages',
                message: 'Long press a message in any chat and choose Star to save it here.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final item = state.items[i];
                final m = item.message;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () =>
                      openChat(context, m.conversationId, messageId: m.id),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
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
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      m.isMe ? 'You > ${item.conversationName}' : item.conversationName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.labelLarge?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.lavenderDark),
                                    ),
                                  ),
                                  Text(
                                    '${DateFormatter.dayLabel(m.time)}, ${DateFormatter.clock(m.time)}',
                                    style: text.labelSmall
                                        ?.copyWith(color: context.palette.textSecondary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(m.previewText,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodyLarge),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove star',
                          icon: const Icon(Icons.star_rounded, color: AppColors.lavenderDark),
                          onPressed: () =>
                              context.read<StarredMessagesBloc>().add(StarRemoved(item)),
                        ),
                      ],
                    ),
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
