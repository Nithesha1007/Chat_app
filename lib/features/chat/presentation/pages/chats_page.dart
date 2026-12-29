import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/open_chat.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/core/widgets/soft_blobs.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/message_search_result.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/cubit/selected_chat_cubit.dart';
import 'package:namma_chat/features/chat/presentation/pages/chat_room_page.dart';
import 'package:namma_chat/features/chat/presentation/widgets/chat_actions_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/conversation_tile.dart';
import 'package:namma_chat/features/chat/presentation/widgets/new_chat_sheet.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';
import 'package:namma_chat/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:namma_chat/features/secret/presentation/bloc/secret_space_bloc.dart';
import 'package:namma_chat/features/stories/presentation/bloc/stories_bloc.dart';
import 'package:namma_chat/features/stories/presentation/widgets/add_story_sheet.dart';
import 'package:namma_chat/injection_container.dart';

class ChatsPage extends StatefulWidget {
  const ChatsPage({super.key});

  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage> {
  bool _searching = false;
  bool _wasWide = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _searchCtrl.clear();
      context.read<ChatListBloc>().add(const ChatListSearchChanged(''));
    }
  }

  String _firstName(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    if (auth is AuthAuthenticated) {
      final parts = auth.user.name.trim().split(' ');
      if (parts.isNotEmpty && parts.first.isNotEmpty) return parts.first;
    }
    return 'there';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final compact = context.isCompact;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wide = isTwoPane(context);

    if (_wasWide && !wide) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<SelectedChatCubit>().clear();
      });
    }
    _wasWide = wide;

    final leftPane = Scaffold(
      backgroundColor: AppColors.ink,
        floatingActionButton: Padding(
          padding: EdgeInsets.only(bottom: compact ? 76 : 8),
          child: FloatingActionButton(
            shape: const CircleBorder(),
            backgroundColor: AppColors.lavender,
            foregroundColor: AppColors.ink,
            tooltip: 'Create',
            onPressed: () => showCreateSheet(context),
            child: const Icon(Icons.edit_rounded),
          ),
        ),
      body: Stack(
        children: [
          // Top dark header + Stories
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_searching)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            autofocus: true,
                            style: const TextStyle(color: AppColors.cream),
                            cursorColor: AppColors.lavender,
                            onChanged: (v) => context
                                .read<ChatListBloc>()
                                .add(ChatListSearchChanged(v)),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: AppColors.cream.withValues(alpha: 0.12),
                              hintText: 'Search chats and messages',
                              hintStyle: TextStyle(
                                color: AppColors.cream.withValues(alpha: 0.6),
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: AppColors.cream.withValues(alpha: 0.7),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DarkHeaderButton(
                          tooltip: 'Close search',
                          icon: Icons.close_rounded,
                          onPressed: _toggleSearch,
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome ${_firstName(context)} 👋',
                                style: TextStyle(
                                  fontSize: 13,
                                  color:
                                      AppColors.cream.withValues(alpha: 0.65),
                                ),
                              ),
                              const Text(
                                'Namma Chat',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.cream,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DarkHeaderButton(
                          tooltip: 'Contacts',
                          icon: Icons.people_outline_rounded,
                          onPressed: () => context.push('/contacts'),
                        ),
                        const SizedBox(width: 8),
                        DarkHeaderButton(
                          tooltip: 'Search',
                          icon: Icons.search_rounded,
                          onPressed: _toggleSearch,
                        ),
                        const SizedBox(width: 8),
                        BlocBuilder<NotificationsBloc, NotificationsState>(
                          buildWhen: (p, c) => p.unreadCount != c.unreadCount,
                          builder: (context, nState) => DarkHeaderButton(
                            tooltip: 'Notifications',
                            icon: Icons.notifications_none_rounded,
                            badge: nState.unreadCount,
                            onPressed: () => context.push('/activity'),
                          ),
                        ),
                      ],
                    ),
                  if (!_searching) ...[
                    const SizedBox(height: 16),
                    const _StoriesStrip(),
                  ],
                ],
              ),
            ),
          ),

          // Draggable light sheet for Recent Chats
          DraggableScrollableSheet(
            initialChildSize: _searching ? 0.86 : 0.64,
            minChildSize: _searching ? 0.86 : 0.64,
            maxChildSize: 0.94,
            builder: (context, scrollController) => Container(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 6),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.tan.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 16, 8),
                    child: Row(
                      children: [
                        Text(
                          _searching ? 'Search Results' : 'Recent Chat',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        IconButton(
                          tooltip: 'Refresh',
                          icon: Icon(
                            Icons.refresh_rounded,
                            size: 20,
                            color: palette.textSecondary,
                          ),
                          onPressed: () {
                            context
                                .read<ChatListBloc>()
                                .add(const ChatListRefreshed());
                            context
                                .read<ContactsBloc>()
                                .add(const ContactsStarted());
                            context
                                .read<StoriesBloc>()
                                .add(const StoriesStarted());
                          },
                        ),
                        const Spacer(),
                        BlocBuilder<ChatListBloc, ChatListState>(
                          buildWhen: (p, c) =>
                              p.archived.length != c.archived.length,
                          builder: (context, state) => InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => context.push('/archived'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? palette.surfaceAlt
                                    : AppColors.creamDark,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.archive_outlined,
                                    size: 16,
                                    color: palette.textPrimary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    state.archived.isEmpty
                                        ? 'Archive Chat'
                                        : 'Archive (${state.archived.length})',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: BlocBuilder<ChatListBloc, ChatListState>(
                      builder: (context, state) {
                        switch (state.status) {
                          case ChatListStatus.initial:
                          case ChatListStatus.loading:
                            return const Center(
                                child: CircularProgressIndicator.adaptive());
                          case ChatListStatus.failure:
                            return EmptyState(
                              icon: Icons.cloud_off_rounded,
                              title: 'Something went wrong',
                              message: state.errorMessage ??
                                  'Could not load chats.',
                              actionLabel: 'Retry',
                              onAction: () => context
                                  .read<ChatListBloc>()
                                  .add(const ChatListStarted()),
                            );
                          case ChatListStatus.success:
                            return _ChatList(
                              state: state,
                              scrollController: scrollController,
                            );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: BlocListener<ChatListBloc, ChatListState>(
        listener: (context, listState) {
          final selectedId =
              context.read<SelectedChatCubit>().state.conversationId;
          if (selectedId != null) {
            final conv = listState.byId(selectedId);
            if (conv == null || conv.isArchived) {
              context.read<SelectedChatCubit>().clear();
            }
          }
        },
        child: wide
            ? Row(
                children: [
                  SizedBox(
                    width: context.isExpanded ? 420 : 380,
                    child: leftPane,
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: BlocBuilder<SelectedChatCubit, SelectedChatState>(
                      builder: (context, selected) {
                        final id = selected.conversationId;
                        if (id == null) {
                          return Scaffold(
                            backgroundColor: palette.surface,
                            body: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 280,
                                    child: SoftBlobs(
                                      variant: SoftBlobVariant.empty,
                                      height: 200,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Select a chat to start messaging',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: palette.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }
                        final unread =
                            context.read<ChatListBloc>().state.byId(id)?.unreadCount ??
                                0;
                        return MultiBlocProvider(
                          key: ValueKey('${id}_${selected.jumpToMessageId}'),
                          providers: [
                            BlocProvider(
                              create: (_) => sl<ChatRoomBloc>()
                                ..add(ChatRoomStarted(
                                  id,
                                  unreadCount: unread,
                                  jumpToMessageId: selected.jumpToMessageId,
                                )),
                            ),
                            BlocProvider(
                              create: (_) => sl<SecretSpaceBloc>()
                                ..add(SecretSpaceInitialized(id)),
                            ),
                          ],
                          child: ChatRoomPage(
                            conversationId: id,
                            embedded: true,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              )
            : leftPane,
      ),
    );
  }
}

class _StoriesStrip extends StatelessWidget {
  const _StoriesStrip();

  @override
  Widget build(BuildContext context) {
    final storiesState = context.watch<StoriesBloc>().state;
    final contacts = context.watch<ContactsBloc>().state.contacts;
    final storyGroups = storiesState.byAuthor;
    final storyAuthorIds = storyGroups.map((g) => g.authorId).toSet();
    final onlineWithoutStory = contacts
        .where((c) => c.isOnline && !storyAuthorIds.contains(c.id))
        .toList();

    final hasMyStory = storyAuthorIds.contains('me');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Story',
              style: TextStyle(
                color: AppColors.cream,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => context.push('/stories'),
              child: const Text(
                'See all',
                style: TextStyle(
                  color: AppColors.lavender,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 86,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _AddStoryItem(
                hasMyStory: hasMyStory,
                onTap: () => hasMyStory
                    ? context.push('/story/me')
                    : showAddStorySheet(context),
                onAddTap: () => showAddStorySheet(context),
              ),
              const SizedBox(width: 14),
              for (final g in storyGroups)
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: GestureDetector(
                    onTap: () => context.push('/story/${g.authorId}'),
                    child: SizedBox(
                      width: 62,
                      child: Column(
                        children: [
                          Container(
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
                                  : Border.all(
                                      color: AppColors.tan.withValues(alpha: 0.7),
                                      width: 1.4,
                                    ),
                            ),
                            child: AppAvatar(
                              name: g.authorName,
                              size: 50,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            g.authorId == 'me'
                                ? 'Your story'
                                : g.authorName.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              for (final c in onlineWithoutStory)
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: GestureDetector(
                    onTap: () =>
                        context.read<ContactsBloc>().add(ContactChatRequested(c)),
                    child: SizedBox(
                      width: 62,
                      child: Column(
                        children: [
                          AppAvatar(name: c.name, size: 54, isOnline: true),
                          const SizedBox(height: 6),
                          Text(
                            c.name.split(' ').first,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.85),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddStoryItem extends StatelessWidget {
  const _AddStoryItem({
    required this.hasMyStory,
    required this.onTap,
    required this.onAddTap,
  });

  final bool hasMyStory;
  final VoidCallback onTap;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 62,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  painter: _DashedCirclePainter(
                    color: AppColors.cream.withValues(alpha: 0.45),
                  ),
                  child: SizedBox(
                    width: 54,
                    height: 54,
                    child: Center(
                      child: Icon(
                        Icons.add_rounded,
                        color: AppColors.cream.withValues(alpha: 0.9),
                        size: 26,
                      ),
                    ),
                  ),
                ),
                if (hasMyStory)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: GestureDetector(
                      onTap: onAddTap,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: AppColors.lavender,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.add_rounded,
                            size: 14, color: AppColors.ink),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Add Story',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.85),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    const dashes = 16;
    const gap = math.pi / dashes;
    final rect = Offset.zero & size;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect.deflate(1), i * 2 * gap, gap * 1.2, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter old) => old.color != color;
}

class _ChatList extends StatelessWidget {
  const _ChatList({required this.state, required this.scrollController});

  final ChatListState state;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final searching = state.query.trim().isNotEmpty;
    final chats = state.visible;
    final hits = state.messageResults;

    final rows = <Object>[];
    if (searching) {
      if (chats.isNotEmpty) rows..add('Chats')..addAll(chats);
      if (hits.isNotEmpty) rows..add('Messages')..addAll(hits);
    } else {
      rows.addAll(chats);
    }

    if (rows.isEmpty) {
      return ListView(
        controller: scrollController,
        children: [
          const SizedBox(height: 24),
          EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: searching ? 'Nothing found' : 'No chats yet',
            message: searching
                ? 'Try a different name or word.'
                : 'Tap the pencil button to start a conversation.',
          ),
        ],
      );
    }

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row is String) return _SectionHeader(row);
        if (row is MessageSearchResult) {
          return _MessageHitTile(hit: row, query: state.query.trim());
        }
        return _SwipeTile(conversation: row as ConversationEntity);
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.lavenderDark,
                fontWeight: FontWeight.w800,
              ),
        ),
      );
}

class _SwipeTile extends StatelessWidget {
  const _SwipeTile({required this.conversation});
  final ConversationEntity conversation;

  @override
  Widget build(BuildContext context) {
    final c = conversation;
    final bloc = context.read<ChatListBloc>();

    Widget bg(Alignment align, Color color, IconData icon, String label) =>
        Container(
          color: color,
          alignment: align,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.ink),
              Text(label,
                  style: const TextStyle(fontSize: 12, color: AppColors.ink)),
            ],
          ),
        );

    return Column(
      children: [
        Dismissible(
          key: ValueKey('chat_${c.id}'),
          background: bg(
            Alignment.centerLeft,
            AppColors.lavenderLight,
            c.isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
            c.isPinned ? 'Unpin' : 'Pin',
          ),
          secondaryBackground: bg(
            Alignment.centerRight,
            AppColors.tan,
            Icons.archive_outlined,
            'Archive',
          ),
          confirmDismiss: (direction) async {
            if (direction == DismissDirection.startToEnd) {
              bloc.add(ChatPinToggled(c.id));
            } else {
              bloc.add(ChatArchiveToggled(c.id));
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                  content: Text('Archived ${c.name}'),
                  action: SnackBarAction(
                    label: 'Undo',
                    textColor: AppColors.lavender,
                    onPressed: () => bloc.add(ChatArchiveToggled(c.id)),
                  ),
                ));
            }
            return false;
          },
          child: ConversationTile(
            conversation: c,
            selected: isTwoPane(context) &&
                context.watch<SelectedChatCubit>().state.conversationId ==
                    c.id,
            onTap: () => openChat(context, c.id),
            onLongPress: () => showConversationActions(context, c),
          ),
        ),
        Divider(
          indent: 76,
          endIndent: 20,
          color: AppColors.tan.withValues(alpha: 0.35),
        ),
      ],
    );
  }
}

class _MessageHitTile extends StatelessWidget {
  const _MessageHitTile({required this.hit, required this.query});
  final MessageSearchResult hit;
  final String query;

  List<InlineSpan> _snippet(String text, TextStyle? base) {
    final i = text.toLowerCase().indexOf(query.toLowerCase());
    if (i < 0) return [TextSpan(text: text, style: base)];
    final from = i > 24 ? i - 24 : 0;
    final end = i + query.length;
    return [
      TextSpan(
          text: '${from > 0 ? '...' : ''}${text.substring(from, i)}',
          style: base),
      TextSpan(
        text: text.substring(i, end),
        style: base?.copyWith(
          fontWeight: FontWeight.w800,
          backgroundColor: AppColors.tan.withValues(alpha: 0.6),
        ),
      ),
      TextSpan(text: text.substring(end), style: base),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final m = hit.message;
    final text = Theme.of(context).textTheme;
    final body = m.previewText;
    return Column(
      children: [
        ListTile(
          leading: AppAvatar(name: hit.conversationName, size: 44),
          title: Row(
            children: [
              Expanded(
                child: Text(hit.conversationName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              Text(DateFormatter.chatTime(m.time),
                  style: text.labelSmall
                      ?.copyWith(color: context.palette.textSecondary)),
            ],
          ),
          subtitle: Text.rich(
            TextSpan(children: _snippet(body, text.bodyMedium)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => openChat(context, m.conversationId, messageId: m.id),
        ),
        Divider(
          indent: 76,
          endIndent: 20,
          color: AppColors.tan.withValues(alpha: 0.35),
        ),
      ],
    );
  }
}
