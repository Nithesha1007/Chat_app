import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/format.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';
import 'package:namma_chat/features/calls/presentation/bloc/calls_bloc.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';

class CallsPage extends StatefulWidget {
  const CallsPage({super.key});

  @override
  State<CallsPage> createState() => _CallsPageState();
}

class _CallsPageState extends State<CallsPage> {
  bool _missedOnly = false;

  void _startCall({
    String? contactId,
    required String name,
    required bool isVideo,
  }) {
    final uri = Uri(
      path: '/call',
      queryParameters: {
        if (contactId != null) 'contactId': contactId,
        'name': name,
        'video': isVideo ? '1' : '0',
        'incoming': '0',
      },
    );
    context.push(uri.toString());
  }

  void _simulateIncoming(BuildContext context) {
    final contacts = context.read<ContactsBloc>().state.contacts;
    final c = contacts.isNotEmpty ? contacts.first : null;
    final uri = Uri(
      path: '/incoming-call',
      queryParameters: {
        if (c != null) 'contactId': c.id,
        'name': c?.name ?? 'Priya',
        'video': '0',
      },
    );
    context.push(uri.toString());
  }

  Future<void> _showNewCallSheet(BuildContext context) async {
    final contacts = context.read<ContactsBloc>().state.contacts;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (sheetCtx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'New call',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (contacts.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No contacts yet.'),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: contacts.length,
                  itemBuilder: (_, i) {
                    final c = contacts[i];
                    return ListTile(
                      leading: AppAvatar(
                        name: c.name,
                        size: 42,
                        isOnline: c.isOnline,
                      ),
                      title: Text(c.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Audio call',
                            icon: const Icon(Icons.call_rounded,
                                color: AppColors.lavenderDark),
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              _startCall(
                                  contactId: c.id, name: c.name, isVideo: false);
                            },
                          ),
                          IconButton(
                            tooltip: 'Video call',
                            icon: const Icon(Icons.videocam_rounded,
                                color: AppColors.lavenderDark),
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              _startCall(
                                  contactId: c.id, name: c.name, isVideo: true);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final compact = context.isCompact;

    return DarkHeaderScaffold(
      title: 'Calls',
      actions: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.cream.withValues(alpha: 0.10),
          ),
          child: PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded,
                color: AppColors.cream, size: 22),
            onSelected: (value) {
              if (value == 'clear') {
                context.read<CallsBloc>().add(const CallsCleared());
              } else if (value == 'sim') {
                _simulateIncoming(context);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'sim',
                child: Text('Simulate incoming call'),
              ),
              PopupMenuItem(
                value: 'clear',
                child: Text('Clear all'),
              ),
            ],
          ),
        ),
      ],
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: compact ? 76 : 8),
        child: FloatingActionButton(
          shape: const CircleBorder(),
          backgroundColor: AppColors.lavender,
          foregroundColor: AppColors.ink,
          tooltip: 'New call',
          onPressed: () => _showNewCallSheet(context),
          child: const Icon(Icons.add_call),
        ),
      ),
      body: ResponsiveCenter(
        maxWidth: 720,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('All')),
                  ButtonSegment(value: true, label: Text('Missed')),
                ],
                selected: {_missedOnly},
                onSelectionChanged: (s) =>
                    setState(() => _missedOnly = s.first),
              ),
            ),
            Expanded(
              child: BlocBuilder<CallsBloc, CallsState>(
                builder: (context, state) {
                  if (state.loading) {
                    return const Center(
                        child: CircularProgressIndicator.adaptive());
                  }
                  final items = _missedOnly
                      ? state.calls
                          .where((c) => c.direction == CallDirection.missed)
                          .toList()
                      : state.calls;
                  if (items.isEmpty) {
                    return EmptyState(
                      icon: Icons.call_rounded,
                      title: _missedOnly ? 'No missed calls' : 'No calls yet',
                      message: _missedOnly
                          ? 'You have not missed any calls.'
                          : 'Tap the call button to start a call.',
                    );
                  }
                  return ListView.separated(
                    padding: EdgeInsets.only(bottom: compact ? 96 : 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => Divider(
                      indent: 76,
                      endIndent: 20,
                      color: AppColors.tan.withValues(alpha: 0.35),
                    ),
                    itemBuilder: (context, i) {
                      final entry = items[i];
                      final isMissed = entry.direction == CallDirection.missed;
                      final arrowIcon = switch (entry.direction) {
                        CallDirection.incoming => Icons.call_received_rounded,
                        CallDirection.outgoing => Icons.call_made_rounded,
                        CallDirection.missed => Icons.call_missed_rounded,
                      };
                      final arrowColor =
                          isMissed ? palette.danger : AppColors.online;
                      final dur = entry.durationSeconds > 0
                          ? ' · ${formatDuration(Duration(seconds: entry.durationSeconds))}'
                          : '';

                      return Dismissible(
                        key: ValueKey('call_${entry.id}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) =>
                            context.read<CallsBloc>().add(CallDeleted(entry.id)),
                        background: Container(
                          color: palette.danger.withValues(alpha: 0.15),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: Icon(Icons.delete_outline_rounded,
                              color: palette.danger),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 4),
                          leading: AppAvatar(name: entry.name, size: 48),
                          title: Text(
                            entry.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: isMissed
                                  ? palette.danger
                                  : palette.textPrimary,
                            ),
                          ),
                          subtitle: Row(
                            children: [
                              Icon(arrowIcon, size: 15, color: arrowColor),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  '${DateFormatter.chatTime(entry.time)}$dur',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      TextStyle(color: palette.textSecondary),
                                ),
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            tooltip:
                                entry.isVideo ? 'Video call' : 'Audio call',
                            icon: Icon(
                              entry.isVideo
                                  ? Icons.videocam_rounded
                                  : Icons.call_rounded,
                              color: AppColors.lavenderDark,
                            ),
                            onPressed: () => _startCall(
                              contactId: entry.contactId,
                              name: entry.name,
                              isVideo: entry.isVideo,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
