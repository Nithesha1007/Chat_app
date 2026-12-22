import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/stories/presentation/bloc/stories_bloc.dart';
import 'package:namma_chat/features/stories/presentation/widgets/add_story_sheet.dart';

class AllStoriesPage extends StatelessWidget {
  const AllStoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return DarkHeaderScaffold(
      title: 'Stories',
      showBack: true,
      actions: [
        DarkHeaderButton(
          tooltip: 'Add story',
          icon: Icons.add_rounded,
          onPressed: () => showAddStorySheet(context),
        ),
      ],
      body: ResponsiveCenter(
        maxWidth: 720,
        child: BlocBuilder<StoriesBloc, StoriesState>(
          builder: (context, state) {
            final groups = state.byAuthor;
            if (state.loading) {
              return const Center(child: CircularProgressIndicator.adaptive());
            }
            if (groups.isEmpty) {
              return EmptyState(
                icon: Icons.auto_stories_outlined,
                title: 'No stories yet',
                message: 'Share a text or photo story with your contacts.',
                actionLabel: 'Add story',
                onAction: () => showAddStorySheet(context),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: groups.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final g = groups[i];
                final latest = g.stories.last;
                return Container(
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: palette.border.withValues(alpha: 0.4),
                    ),
                  ),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: g.hasUnseen
                            ? const LinearGradient(
                                colors: [AppColors.lavender, AppColors.tan],
                              )
                            : null,
                        border: g.hasUnseen
                            ? null
                            : Border.all(color: AppColors.tan, width: 1.5),
                      ),
                      child: AppAvatar(name: g.authorName, size: 46),
                    ),
                    title: Text(
                      g.authorId == 'me' ? 'Your story' : g.authorName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${g.stories.length} ${g.stories.length == 1 ? 'story' : 'stories'} · ${DateFormatter.clock(latest.createdAt)}',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                    onTap: () => context.push('/story/${g.authorId}'),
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
