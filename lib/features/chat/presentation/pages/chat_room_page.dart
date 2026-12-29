import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/app_router.dart';
import 'package:namma_chat/core/services/notification_sound_service.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/theme/bubble_colors.dart';
import 'package:namma_chat/core/theme/chat_wallpapers.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/core/widgets/message_bubble.dart';
import 'package:namma_chat/core/widgets/message_input_bar.dart';
import 'package:namma_chat/core/widgets/reaction_burst.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/domain/usecases/run_ai_tool.dart';
import 'package:namma_chat/features/ai/presentation/widgets/ai_sheets.dart';
import 'package:namma_chat/features/ai/presentation/widgets/smart_reply_bar.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_list_bloc.dart';
import 'package:namma_chat/features/canvas/presentation/widgets/canvas_home_view.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/reaction_catalog.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/services/attachment_picker.dart';
import 'package:namma_chat/features/chat/presentation/widgets/attach_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/create_poll_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/doodle_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/message_actions_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/message_attachment_view.dart';
import 'package:namma_chat/features/chat/presentation/widgets/reaction_details_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/voice_recorder_bar.dart';
import 'package:namma_chat/features/secret/presentation/bloc/secret_space_bloc.dart';
import 'package:namma_chat/features/secret/presentation/widgets/secret_space_view.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:namma_chat/injection_container.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({
    super.key,
    required this.conversationId,
    this.embedded = false,
  });

  final String conversationId;
  final bool embedded;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _searchInput = TextEditingController();
  final _itemScroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  List<String> _smartReplies = const [];

  bool _showJump = false;
  bool _wasEditing = false;
  bool _recording = false;
  bool _searching = false;
  String _query = '';
  int _matchPos = 0;
  int _lastCount = 0;
  String? _activeBurstEmoji;
  int _activeBurstKey = 0;

  /// text after "@" while the user is typing a mention (null = not mentioning)
  String? _mentionQuery;

  @override
  void initState() {
    super.initState();
    _positions.itemPositions.addListener(_onPositions);
    _input.addListener(_onInputChanged);
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_onPositions);
    _input.removeListener(_onInputChanged);
    _input.dispose();
    _focus.dispose();
    _searchInput.dispose();
    super.dispose();
  }

  // ---------------- scrolling ----------------

  /// The list is reversed: index 0 = newest message (bottom of the screen).
  void _onPositions() {
    final pos = _positions.itemPositions.value;
    if (pos.isEmpty) return;
    final minIndex = pos.map((p) => p.index).reduce(math.min);
    final show = minIndex > 1;
    if (show == _showJump) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _showJump = show);
    });
  }

  void _jumpToBottom() {
    if (!_itemScroll.isAttached) return;
    _itemScroll.scrollTo(
      index: 0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  // ---------------- search ----------------

  bool _isMatch(MessageEntity m) =>
      !m.isDeleted &&
      !m.isSystem &&
      (m.text.toLowerCase().contains(_query) ||
          (m.fileName?.toLowerCase().contains(_query) ?? false));

  List<int> _matches(List<MessageEntity> messages) {
    if (_query.isEmpty) return const [];
    return [
      for (var i = 0; i < messages.length; i++)
        if (_isMatch(messages[i])) i,
    ];
  }

  void _scrollToMatch(int total, List<int> matches) {
    if (matches.isEmpty || !_itemScroll.isAttached) return;
    final index = total - 1 - matches[_matchPos.clamp(0, matches.length - 1)];
    _itemScroll.scrollTo(
      index: index,
      alignment: 0.4,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value.trim().toLowerCase());
    final messages = context.read<ChatRoomBloc>().state.messages;
    final matches = _matches(messages);
    if (matches.isNotEmpty) {
      _matchPos = matches.length - 1;
      _scrollToMatch(messages.length, matches);
    }
  }

  void _stepMatch(int delta, List<MessageEntity> messages) {
    final matches = _matches(messages);
    if (matches.isEmpty) return;
    setState(() => _matchPos = (_matchPos + delta + matches.length) % matches.length);
    _scrollToMatch(messages.length, matches);
  }

  void _startSearch() => setState(() {
        _searching = true;
        _query = '';
        _matchPos = 0;
        _searchInput.clear();
      });

  void _stopSearch() => setState(() {
        _searching = false;
        _query = '';
        _searchInput.clear();
      });

  // ---------------- @mentions (groups) ----------------

  String? _currentMention() {
    final conv = context.read<ChatListBloc>().state.byId(widget.conversationId);
    if (conv == null || !conv.isGroup || conv.hasLeft) return null;
    final sel = _input.selection;
    final cursor = sel.isValid ? sel.baseOffset : _input.text.length;
    if (cursor < 0 || cursor > _input.text.length) return null;
    final before = _input.text.substring(0, cursor);
    return RegExp(r'(?:^|\s)@(\w*)$').firstMatch(before)?.group(1);
  }

  void _onInputChanged() {
    final q = _currentMention();
    if (q != _mentionQuery && mounted) setState(() => _mentionQuery = q);
  }

  /// "@Pri" -> "@Priya " (first name of the picked member)
  void _insertMention(GroupMember member) {
    final text = _input.text;
    final sel = _input.selection;
    final cursor = sel.isValid ? sel.baseOffset : text.length;
    final before = text.substring(0, cursor);
    final at = before.lastIndexOf('@');
    if (at < 0) return;
    final newBefore = '${before.substring(0, at)}@${member.name.split(' ').first} ';
    _input.value = TextEditingValue(
      text: newBefore + text.substring(cursor),
      selection: TextSelection.collapsed(offset: newBefore.length),
    );
    _focus.requestFocus();
  }

  // ---------------- sending ----------------

  Future<void> _send(String text) async {
    final secretBloc = context.read<SecretSpaceBloc>();
    if (await secretBloc.tryUnlock(text)) {
      _input.clear();
      return;
    }
    if (!mounted) return;
    final bloc = context.read<ChatRoomBloc>();
    if (_smartReplies.isNotEmpty) {
      setState(() => _smartReplies = const []);
    }
    if (bloc.state.editing != null) {
      bloc.add(ChatMessageEdited(text));
    } else {
      bloc.add(ChatMessageSent(text));
    }
  }

  Future<void> _loadSmartReplies(String incomingText) async {
    final res = await sl<RunAiTool>()(
      AiRequest(tool: AiToolType.smartReply, text: incomingText),
    );
    if (!mounted) return;
    res.fold(
      (_) {},
      (r) {
        if (r.items.isNotEmpty) {
          setState(() => _smartReplies = r.items);
        }
      },
    );
  }

  void _cancelComposer() {
    context.read<ChatRoomBloc>().add(const ChatComposerCancelled());
    _input.clear();
  }

  Future<void> _attach() async {
    if (kIsWeb) {
      AppSnackBar.show(context, 'Attachments work on the mobile app');
      return;
    }
    final kind = await showAttachSheet(context);
    if (kind == null || !mounted) return;
    if (kind == AttachKind.canvas) {
      await _attachCanvas();
      return;
    }
    if (kind == AttachKind.poll) {
      final poll = await showCreatePollSheet(context);
      if (poll != null && mounted) {
        context.read<ChatRoomBloc>().add(
              ChatAttachmentSent(
                AttachmentData(type: MessageType.poll, path: '', poll: poll),
                caption: poll.question,
              ),
            );
      }
      return;
    }
    if (kind == AttachKind.doodle) {
      final path = await showDoodleSheet(context, title: 'Send doodle');
      if (path != null && mounted) {
        context.read<ChatRoomBloc>().add(
              ChatAttachmentSent(
                AttachmentData(
                  type: MessageType.image,
                  path: path,
                  fileName: 'doodle.png',
                  isDoodle: true,
                ),
              ),
            );
      }
      return;
    }
    if (kind == AttachKind.puzzle) {
      final isGroup = context
              .read<ChatListBloc>()
              .state
              .conversations
              .where((c) => c.id == widget.conversationId)
              .firstOrNull
              ?.isGroup ??
          false;
      final sent = await context.push<bool>(
        '/puzzle/create?chatId=${widget.conversationId}&group=${isGroup ? 1 : 0}',
      );
      if (sent == true && mounted) {
        context.read<ChatRoomBloc>().add(const ChatRoomRefreshed());
      }
      return;
    }
    try {
      final data = await AttachmentPicker.pick(kind);
      if (data == null || !mounted) return;
      final caption = _input.text.trim();
      _input.clear();
      context.read<ChatRoomBloc>().add(ChatAttachmentSent(data, caption: caption));
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(context, 'Could not attach the file', isError: true);
      }
    }
  }

  Future<void> _attachCanvas() async {
    final boards = context.read<CanvasListBloc>().state.boards;
    final picked = await showModalBottomSheet<CanvasBoard>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.lavender,
                child: Icon(Icons.add_rounded, color: AppColors.ink),
              ),
              title: const Text('Create new canvas',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(ctx);
                showCreateCanvasSheet(context);
              },
            ),
            if (boards.isNotEmpty) const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: boards.length,
                itemBuilder: (_, i) {
                  final b = boards[i];
                  return ListTile(
                    leading: const Icon(Icons.draw_outlined,
                        color: AppColors.lavenderDark),
                    title: Text(b.title,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () => Navigator.pop(ctx, b),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    context.read<ChatRoomBloc>().add(
          ChatAttachmentSent(
            AttachmentData(
              type: MessageType.canvas,
              path: picked.thumbnailPath ?? '',
              fileName: picked.id,
            ),
            caption: picked.title,
          ),
        );
  }

  void _sendVoice(String path, int durationMs) {
    setState(() => _recording = false);
    context.read<ChatRoomBloc>().add(ChatAttachmentSent(
          AttachmentData(type: MessageType.voice, path: path, durationMs: durationMs),
        ));
  }

  Future<void> _openInfo() async {
    await context.push('/chat/${widget.conversationId}/info');
    // messages may have changed in Chat info / Group info
    if (mounted) context.read<ChatRoomBloc>().add(const ChatRoomRefreshed());
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final conversation = context.select(
      (ChatListBloc b) => b.state.byId(widget.conversationId),
    );
    final settings = context.watch<SettingsCubit>().state;
    final myBubbleColor = BubbleColors.colorAt(
      settings.bubbleColorIndex,
      Theme.of(context).brightness,
    );
    final otherName = conversation?.name ?? 'Chat';

    return BlocBuilder<ChatRoomBloc, ChatRoomState>(
      builder: (context, state) {
        final matches = _matches(state.messages);
        final currentMatch = _searching && matches.isNotEmpty
            ? matches[_matchPos.clamp(0, matches.length - 1)]
            : -1;

        return DarkHeaderScaffold(
          showBack: !widget.embedded && !_searching,
          leading: _searching
              ? DarkHeaderButton(
                  tooltip: 'Close search',
                  icon: Icons.arrow_back_rounded,
                  onPressed: _stopSearch,
                )
              : null,
          titleWidget: _searching
              ? _buildSearchField()
              : _buildHeaderTitle(context, conversation),
          actions: _searching
              ? _buildSearchActions(state, matches)
              : _buildHeaderActions(context, conversation),
          body: BlocBuilder<SecretSpaceBloc, SecretSpaceState>(
            buildWhen: (p, c) => p.isUnlocked != c.isUnlocked,
            builder: (context, secret) => secret.isUnlocked
                ? const SecretSpaceView()
                : BlocBuilder<SettingsCubit, SettingsEntity>(
            buildWhen: (p, c) => p.wallpaperIndex != c.wallpaperIndex,
            builder: (context, settings) => ColoredBox(
              color: ChatWallpapers.colorAt(
                settings.wallpaperIndex,
                Theme.of(context).brightness,
              ),
              child: ResponsiveCenter(
                maxWidth: 720,
                child: MultiBlocListener(
                  listeners: [
                    // 1) keep the chat list (last message, unread) up to date
                    BlocListener<ChatRoomBloc, ChatRoomState>(
                      listenWhen: (p, c) =>
                          p.messages != c.messages ||
                          p.status != c.status ||
                          p.forwardTick != c.forwardTick,
                      listener: (context, s) {
                        context.read<ChatListBloc>().add(const ChatListRefreshed());
                        if (s.messages.length > _lastCount && s.messages.isNotEmpty) {
                          final last = s.messages.last;
                          if (last.isMe) {
                            _jumpToBottom();
                          } else if (_lastCount > 0) {
                            final cur = context.read<SettingsCubit>().state;
                            if (cur.notificationSound &&
                                !(conversation?.isMuted ?? false)) {
                              sl<NotificationSoundService>()
                                  .playIncoming(path: cur.notificationSoundPath);
                            }
                            if (cur.smartRepliesEnabled &&
                                !(conversation?.isBlocked ?? false) &&
                                last.type == MessageType.text &&
                                last.text.isNotEmpty) {
                              _loadSmartReplies(last.text);
                            }
                          }
                        }
                        _lastCount = s.messages.length;
                      },
                    ),
                    // 2) edit / reply started -> fill the text box and focus it
                    BlocListener<ChatRoomBloc, ChatRoomState>(
                      listenWhen: (p, c) =>
                          p.editing?.id != c.editing?.id ||
                          p.replyingTo?.id != c.replyingTo?.id,
                      listener: (context, s) {
                        if (s.editing != null) {
                          _wasEditing = true;
                          _input.text = s.editing!.text;
                          _input.selection =
                              TextSelection.collapsed(offset: _input.text.length);
                          _focus.requestFocus();
                        } else {
                          if (_wasEditing) {
                            _input.clear();
                            _wasEditing = false;
                          }
                          if (s.replyingTo != null) _focus.requestFocus();
                        }
                      },
                    ),
                    // 3) animated reaction burst overlay
                    BlocListener<ChatRoomBloc, ChatRoomState>(
                      listenWhen: (p, c) =>
                          p.burstTick != c.burstTick && c.burstEmoji != null,
                      listener: (context, s) {
                        setState(() {
                          _activeBurstEmoji = s.burstEmoji;
                          _activeBurstKey = s.burstTick;
                        });
                      },
                    ),
                  ],
                  child: Column(
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            _MessageList(
                              state: state,
                              conversation: conversation,
                              otherName: otherName,
                              itemScroll: _itemScroll,
                              positions: _positions,
                              query: _searching ? _query : '',
                              currentMatchIndex: currentMatch,
                              myBubbleColor: myBubbleColor,
                              onFillInput: (t) {
                                _input.text = t;
                                _focus.requestFocus();
                              },
                            ),
                            if (_showJump)
                              Positioned(
                                right: 14,
                                bottom: 10,
                                child: FloatingActionButton.small(
                                  heroTag: null,
                                  tooltip: 'Latest messages',
                                  onPressed: _jumpToBottom,
                                  child: const Icon(Icons.keyboard_arrow_down_rounded),
                                ),
                              ),
                            if (_activeBurstEmoji != null)
                              Positioned.fill(
                                child: ReactionBurstOverlay(
                                  key: ValueKey(_activeBurstKey),
                                  glyph: _activeBurstEmoji!,
                                  onDone: () {
                                    if (mounted) {
                                      setState(() => _activeBurstEmoji = null);
                                    }
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                      _buildBottom(
                        state,
                        conversation,
                        otherName,
                        smartEnabled: settings.smartRepliesEnabled,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ),
        );
      },
    );
  }

  Widget _buildBottom(
    ChatRoomState state,
    ConversationEntity? conversation,
    String name, {
    required bool smartEnabled,
  }) {
    if (conversation?.isGroup ?? false) {
      if (conversation!.hasLeft) {
        return _InfoBar(
          icon: Icons.exit_to_app_rounded,
          text: 'You left this group',
          action: 'Delete chat',
          onAction: () {
            context.read<ChatListBloc>().add(ChatDeleted(conversation.id));
            context.go(AppRoutes.home);
          },
        );
      }
    } else if (conversation?.isBlocked ?? false) {
      return _InfoBar(
        icon: Icons.block_rounded,
        text: 'You blocked $name',
        action: 'Unblock',
        onAction: () =>
            context.read<ChatListBloc>().add(ChatBlockToggled(conversation!.id)),
      );
    }
    if (_searching) return const SizedBox.shrink();
    if (_recording) {
      return VoiceRecorderBar(
        onSend: _sendVoice,
        onCancel: () {
          if (mounted) setState(() => _recording = false);
        },
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (smartEnabled && _smartReplies.isNotEmpty && state.editing == null)
          SmartReplyBar(
            suggestions: _smartReplies,
            onPick: (reply) {
              _input.text = reply;
              _focus.requestFocus();
              setState(() => _smartReplies = const []);
            },
            onDismiss: () => setState(() => _smartReplies = const []),
          ),
        MessageInputBar(
          controller: _input,
          focusNode: _focus,
          isEditing: state.editing != null,
          banner: _buildBanner(state, name, conversation),
          onSend: _send,
          onAttach: _attach,
          onMic: () => setState(() => _recording = true),
          extraTrailing: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _input,
            builder: (context, val, _) {
              if (val.text.trim().isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'Improve message',
                icon: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.lavenderDark,
                  size: 20,
                ),
                onPressed: () => showImproveMessageSheet(
                  context,
                  text: _input.text.trim(),
                  onUse: (improved) {
                    _input.text = improved;
                    _focus.requestFocus();
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// mention suggestions (groups) + reply / edit banner
  Widget? _buildBanner(ChatRoomState state, String otherName, ConversationEntity? conv) {
    final parts = <Widget>[];

    final q = _mentionQuery;
    if (q != null && conv != null && conv.isGroup) {
      final matches = conv.otherMembers
          .where((m) => m.name.toLowerCase().contains(q.toLowerCase()))
          .toList();
      if (matches.isNotEmpty) {
        parts.add(_MentionList(members: matches, onPick: _insertMention));
      }
    }

    if (state.editing != null) {
      parts.add(_ComposerBanner(
        icon: Icons.edit_rounded,
        title: 'Edit message',
        text: state.editing!.text,
        onClose: _cancelComposer,
      ));
    } else if (state.replyingTo != null) {
      final reply = state.replyingTo!;
      parts.add(_ComposerBanner(
        icon: Icons.reply_rounded,
        title: 'Replying to ${reply.isMe ? 'yourself' : (reply.senderName ?? otherName)}',
        text: reply.previewText,
        onClose: _cancelComposer,
      ));
    }

    if (parts.isEmpty) return null;
    return Column(mainAxisSize: MainAxisSize.min, children: parts);
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchInput,
      autofocus: true,
      onChanged: _onQueryChanged,
      style: const TextStyle(color: AppColors.cream),
      cursorColor: AppColors.lavender,
      decoration: InputDecoration(
        filled: true,
        fillColor: AppColors.cream.withValues(alpha: 0.12),
        hintText: 'Search in chat',
        hintStyle: TextStyle(color: AppColors.cream.withValues(alpha: 0.6)),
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
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }

  List<Widget> _buildSearchActions(ChatRoomState state, List<int> matches) {
    final position =
        matches.isEmpty ? 0 : _matchPos.clamp(0, matches.length - 1) + 1;
    return [
      if (_query.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Text(
            '$position/${matches.length}',
            style: TextStyle(
              color: AppColors.cream.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      DarkHeaderButton(
        tooltip: 'Older match',
        icon: Icons.keyboard_arrow_up_rounded,
        onPressed: matches.isEmpty
            ? () {}
            : () => _stepMatch(-1, state.messages),
      ),
      DarkHeaderButton(
        tooltip: 'Newer match',
        icon: Icons.keyboard_arrow_down_rounded,
        onPressed: matches.isEmpty
            ? () {}
            : () => _stepMatch(1, state.messages),
      ),
    ];
  }

  Widget _buildHeaderTitle(
    BuildContext context,
    ConversationEntity? conversation,
  ) {
    final name = conversation?.name ?? 'Chat';
    final online = conversation?.isOnline ?? false;
    final isGroup = conversation?.isGroup ?? false;

    return InkWell(
      onTap: _openInfo,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          AppAvatar(
            name: name,
            size: 44,
            isGroup: isGroup && conversation?.photoPath == null,
            imagePath: conversation?.photoPath,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                BlocBuilder<ChatRoomBloc, ChatRoomState>(
                  buildWhen: (p, c) => p.isTyping != c.isTyping,
                  builder: (context, room) {
                    final label = room.isTyping
                        ? 'typing...'
                        : isGroup
                            ? (conversation!.hasLeft
                                ? 'You left'
                                : conversation.memberSummary)
                            : online
                                ? 'online'
                                : 'tap for info';
                    return Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: room.isTyping
                            ? AppColors.lavender
                            : AppColors.cream.withValues(alpha: 0.65),
                        fontWeight:
                            room.isTyping ? FontWeight.w700 : FontWeight.w400,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildHeaderActions(
    BuildContext context,
    ConversationEntity? conversation,
  ) {
    final isGroup = conversation?.isGroup ?? false;
    final isMuted = conversation?.isMuted ?? false;
    final isBlocked = conversation?.isBlocked ?? false;

    return [
      if (isGroup || !isBlocked) ...[
        DarkHeaderButton(
          tooltip: 'Audio call',
          icon: Icons.call_rounded,
          onPressed: () {
            if (isGroup) {
              AppSnackBar.show(context, 'Group calls come later');
              return;
            }
            if (conversation == null) return;
            final uri = Uri(
              path: '/call',
              queryParameters: {
                if (conversation.contactId != null)
                  'contactId': conversation.contactId!,
                'name': conversation.name,
                'video': '0',
                'incoming': '0',
              },
            );
            context.push(uri.toString());
          },
        ),
        DarkHeaderButton(
          tooltip: 'Video call',
          icon: Icons.videocam_rounded,
          onPressed: () {
            if (isGroup) {
              AppSnackBar.show(context, 'Group calls come later');
              return;
            }
            if (conversation == null) return;
            final uri = Uri(
              path: '/call',
              queryParameters: {
                if (conversation.contactId != null)
                  'contactId': conversation.contactId!,
                'name': conversation.name,
                'video': '1',
                'incoming': '0',
              },
            );
            context.push(uri.toString());
          },
        ),
      ],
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
          onSelected: (value) async {
            switch (value) {
              case 'search':
                _startSearch();
              case 'summarize':
                final lines = context
                    .read<ChatRoomBloc>()
                    .state
                    .messages
                    .where((m) => !m.isSystem && !m.isDeleted && m.text.isNotEmpty)
                    .toList();
                final last50 = lines.length > 50
                    ? lines.sublist(lines.length - 50)
                    : lines;
                await showAiResultSheet(
                  context,
                  title: 'Chat summary',
                  request: AiRequest(
                    tool: AiToolType.summarizeChat,
                    chatLines: [
                      for (final m in last50)
                        AiChatLine(
                          sender: m.isMe ? 'You' : (m.senderName ?? 'Contact'),
                          text: m.text,
                          time: m.time,
                        ),
                    ],
                  ),
                );
              case 'tasks':
                final lines = context
                    .read<ChatRoomBloc>()
                    .state
                    .messages
                    .where((m) => !m.isSystem && !m.isDeleted && m.text.isNotEmpty)
                    .toList();
                final last50 = lines.length > 50
                    ? lines.sublist(lines.length - 50)
                    : lines;
                await showAiResultSheet(
                  context,
                  title: 'Extracted tasks',
                  request: AiRequest(
                    tool: AiToolType.extractTasks,
                    chatLines: [
                      for (final m in last50)
                        AiChatLine(
                          sender: m.isMe ? 'You' : (m.senderName ?? 'Contact'),
                          text: m.text,
                          time: m.time,
                        ),
                    ],
                  ),
                );
              case 'info':
                await _openInfo();
              case 'mute':
                if (conversation != null) {
                  context
                      .read<ChatListBloc>()
                      .add(ChatMuteToggled(conversation.id));
                }
              case 'clear':
                if (conversation != null) {
                  final ok = await showAdaptiveDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog.adaptive(
                      title: const Text('Clear this chat?'),
                      content: const Text(
                          'All messages will be removed. The chat stays in your list.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Clear'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    context
                        .read<ChatListBloc>()
                        .add(ChatCleared(conversation.id));
                    context
                        .read<ChatRoomBloc>()
                        .add(const ChatRoomRefreshed());
                    AppSnackBar.show(context, 'Chat cleared');
                  }
                }
              case 'block':
                if (conversation != null && !isGroup) {
                  context
                      .read<ChatListBloc>()
                      .add(ChatBlockToggled(conversation.id));
                }
              case 'challenge':
                final list = ReactionCatalog.animated;
                final emoji =
                    list[math.Random().nextInt(list.length)].glyph;
                context.read<ChatRoomBloc>().add(
                      ChatAttachmentSent(
                        AttachmentData(
                          type: MessageType.challenge,
                          path: '',
                          challenge: ChallengeData(
                            emoji: emoji,
                            createdAt: DateTime.now(),
                          ),
                        ),
                        caption: emoji,
                      ),
                    );
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'search', child: Text('Search in chat')),
            const PopupMenuItem(value: 'summarize', child: Text('Summarize chat')),
            const PopupMenuItem(value: 'tasks', child: Text('Extract tasks')),
            const PopupMenuItem(value: 'challenge', child: Text('Reaction challenge')),
            const PopupMenuItem(value: 'info', child: Text('Chat info')),
            PopupMenuItem(
              value: 'mute',
              child: Text(isMuted ? 'Unmute notifications' : 'Mute notifications'),
            ),
            const PopupMenuItem(value: 'clear', child: Text('Clear chat')),
            if (!isGroup)
              PopupMenuItem(
                value: 'block',
                child: Text(isBlocked ? 'Unblock' : 'Block'),
              ),
          ],
        ),
      ),
    ];
  }
}

// ---------------------------------------------------------------------------

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.state,
    required this.conversation,
    required this.otherName,
    required this.itemScroll,
    required this.positions,
    required this.query,
    required this.currentMatchIndex,
    required this.myBubbleColor,
    required this.onFillInput,
  });

  final ChatRoomState state;
  final ConversationEntity? conversation;
  final String otherName;
  final ItemScrollController itemScroll;
  final ItemPositionsListener positions;
  final String query;
  final int currentMatchIndex;
  final Color myBubbleColor;
  final ValueChanged<String> onFillInput;

  BubbleTicks _ticks(MessageStatus s) => switch (s) {
        MessageStatus.sent => BubbleTicks.sent,
        MessageStatus.delivered => BubbleTicks.delivered,
        MessageStatus.seen => BubbleTicks.seen,
      };

  @override
  Widget build(BuildContext context) {
    if (state.status == ChatRoomStatus.loading) {
      return const Center(child: CircularProgressIndicator.adaptive());
    }
    if (state.status == ChatRoomStatus.failure) {
      return const EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Could not load messages',
        message: 'Go back and open the chat again.',
      );
    }
    final messages = state.messages;
    if (messages.isEmpty) {
      return const EmptyState(
        icon: Icons.waving_hand_rounded,
        title: 'Say hi!',
        message: 'No messages yet. Send the first one.',
      );
    }
    final isGroup = conversation?.isGroup ?? false;

    // open at the searched message, or at the first unread (first build only)
    var initial = 0;
    final targetId = state.focusMessageId ?? state.firstUnreadId;
    if (targetId != null) {
      final at = messages.indexWhere((m) => m.id == targetId);
      if (at >= 0) initial = messages.length - 1 - at;
    }

    return ScrollablePositionedList.builder(
      itemScrollController: itemScroll,
      itemPositionsListener: positions,
      reverse: true, // newest message stays at the bottom
      initialScrollIndex: initial,
      initialAlignment: initial == 0 ? 0 : 0.5,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      itemCount: messages.length,
      itemBuilder: (context, i) {
        final msgIndex = messages.length - 1 - i;
        final m = messages[msgIndex];
        final older = msgIndex > 0 ? messages[msgIndex - 1] : null;
        final newer =
            msgIndex + 1 < messages.length ? messages[msgIndex + 1] : null;
        final showDate = older == null || !DateFormatter.sameDay(older.time, m.time);
        final showMeta = newer == null ||
            newer.isSystem ||
            newer.isMe != m.isMe ||
            newer.senderName != m.senderName ||
            newer.time.difference(m.time).inMinutes.abs() >= 2;

        final Widget row;
        if (m.isSystem) {
          // "You added Priya"
          row = _Chip(label: m.text, small: true);
        } else {
          final bubble = MessageBubble(
            text: m.text,
            time: m.time,
            isMe: m.isMe,
            ticks: m.isMe && !m.isDeleted ? _ticks(m.status) : null,
            showMeta: showMeta,
            senderName: isGroup && !m.isMe ? m.senderName : null,
            mentions: isGroup,
            replyAuthor: m.replyToIsMe ? 'You' : (m.replyToSender ?? otherName),
            replyText: m.replyToText,
            isEdited: m.isEdited,
            isForwarded: m.isForwarded,
            isDeleted: m.isDeleted,
            isStarred: m.isStarred,
            reactions: m.reactions.values.toList(),
            voiceReactions: m.voiceReactions,
            doodleReactions: m.doodleReactions,
            onReactionTap: () => showReactionDetailsSheet(
              context,
              m,
              onRemoveMine: () => context.read<ChatRoomBloc>().add(
                    ChatReactionToggled(m.id, m.reactions['me'] ?? ''),
                  ),
            ),
            attachment: m.hasAttachment ? MessageAttachmentView(message: m) : null,
            myBubbleColor: myBubbleColor,
            highlight: query,
            isCurrentMatch: msgIndex == currentMatchIndex,
            onLongPress: () => showMessageActions(
              context,
              m,
              onFillInput: onFillInput,
            ),
          );

          // swipe right = reply (bubble snaps back, composer opens)
          row = m.isDeleted
              ? bubble
              : Dismissible(
                  key: ValueKey('swipe_${m.id}'),
                  direction: DismissDirection.startToEnd,
                  confirmDismiss: (_) async {
                    context.read<ChatRoomBloc>().add(ChatReplyStarted(m));
                    return false;
                  },
                  background: const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: Icon(Icons.reply_rounded, color: AppColors.lavenderDark),
                    ),
                  ),
                  child: bubble,
                );
        }

        return Column(
          children: [
            if (showDate) _Chip(label: DateFormatter.dayLabel(m.time)),
            if (state.firstUnreadId == m.id)
              _Chip(
                label: state.unreadAtOpen == 1
                    ? '1 unread message'
                    : '${state.unreadAtOpen} unread messages',
                highlighted: true,
              ),
            row,
          ],
        );
      },
    );
  }
}

/// Date separator, "N unread messages" and group event lines.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    this.highlighted = false,
    this.small = false,
  });
  final String label;
  final bool highlighted;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: small ? 5 : 8),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: small ? 12 : 14,
          vertical: small ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.lavender : AppColors.lavenderLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: small ? 11.5 : 12.5,
                color: highlighted ? AppColors.ink : AppColors.lavenderDark,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}

/// Members matching "@pr" - tap to insert the name.
class _MentionList extends StatelessWidget {
  const _MentionList({required this.members, required this.onPick});
  final List<GroupMember> members;
  final ValueChanged<GroupMember> onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 190),
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border.withValues(alpha: 0.45)),
      ),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          for (final m in members)
            ListTile(
              dense: true,
              leading: AppAvatar(name: m.name, size: 32),
              title: Text(m.name),
              onTap: () => onPick(m),
            ),
        ],
      ),
    );
  }
}

class _ComposerBanner extends StatelessWidget {
  const _ComposerBanner({
    required this.icon,
    required this.title,
    required this.text,
    required this.onClose,
  });

  final IconData icon;
  final String title;
  final String text;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: const Border(left: BorderSide(color: AppColors.lavenderDark, width: 4)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.lavenderDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: theme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800, color: AppColors.lavenderDark)),
                Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.bodySmall),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cancel',
            icon: const Icon(Icons.close_rounded),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// Replaces the input bar: "You blocked X" / "You left this group".
class _InfoBar extends StatelessWidget {
  const _InfoBar({
    required this.icon,
    required this.text,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: context.palette.surface,
        child: Row(
          children: [
            Icon(icon, color: AppColors.error),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
            TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
