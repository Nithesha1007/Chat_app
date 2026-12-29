import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/presentation/widgets/ai_sheets.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/widgets/doodle_sheet.dart';
import 'package:namma_chat/features/chat/presentation/widgets/reaction_picker_bar.dart';
import 'package:namma_chat/features/chat/presentation/widgets/voice_reaction_sheet.dart';

/// Long press on a message: reactions + Reply / Copy / Forward / AI / Edit / Delete.
Future<void> showMessageActions(
  BuildContext context,
  MessageEntity m, {
  ValueChanged<String>? onFillInput,
}) {
  final room = context.read<ChatRoomBloc>();
  final myReaction = m.reactions['me'];

  void useAsReply(String aiText) {
    room.add(ChatReplyStarted(m));
    onFillInput?.call(aiText);
  }

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!m.isDeleted)
            ReactionPickerBar(
              myReaction: myReaction,
              onSelect: (e) {
                Navigator.pop(sheetContext);
                room.add(ChatReactionToggled(m.id, e));
              },
            ),
          if (!m.isDeleted) const Divider(),
          if (!m.isDeleted)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.mic_none_rounded, size: 18),
                      label: const Text('Voice reaction'),
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        final vr = await showVoiceReactionSheet(context);
                        if (vr != null) {
                          room.add(ChatVoiceReactionAdded(m.id, vr));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.gesture_rounded, size: 18),
                      label: const Text('Doodle'),
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        final path = await showDoodleSheet(
                          context,
                          replyContext: m,
                          title: 'Doodle reaction',
                        );
                        if (path != null) {
                          room.add(
                            ChatDoodleReactionAdded(
                              m.id,
                              DoodleReaction(
                                id: 'dr_${DateTime.now().microsecondsSinceEpoch}',
                                user: 'me',
                                path: path,
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          if (!m.isDeleted)
            ListTile(
              leading: const Icon(Icons.reply_rounded),
              title: const Text('Reply'),
              onTap: () {
                Navigator.pop(sheetContext);
                room.add(ChatReplyStarted(m));
              },
            ),
          if (!m.isDeleted && m.text.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.copy_rounded),
              title: const Text('Copy'),
              onTap: () async {
                Navigator.pop(sheetContext);
                await Clipboard.setData(ClipboardData(text: m.text));
                if (context.mounted) AppSnackBar.show(context, 'Message copied');
              },
            ),
          if (!m.isDeleted)
            ListTile(
              leading: Icon(m.isStarred ? Icons.star_outline_rounded : Icons.star_rounded),
              title: Text(m.isStarred ? 'Unstar' : 'Star'),
              onTap: () {
                Navigator.pop(sheetContext);
                room.add(ChatStarToggled(m.id));
              },
            ),
          if (!m.isDeleted)
            ListTile(
              leading: const Icon(Icons.shortcut_rounded),
              title: const Text('Forward'),
              onTap: () {
                Navigator.pop(sheetContext);
                showForwardSheet(context, m);
              },
            ),
          if (m.isMe && !m.isDeleted && m.type == MessageType.text)
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(sheetContext);
                room.add(ChatEditStarted(m));
              },
            ),
          if (!m.isDeleted) ...[
            const Divider(),
            if (m.type == MessageType.text && m.text.isNotEmpty) ...[
              ListTile(
                leading: const Icon(Icons.translate_rounded,
                    color: AppColors.lavenderDark),
                title: const Text('AI: Translate'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickLanguageAndTranslate(context, m.text, useAsReply);
                },
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_rounded,
                    color: AppColors.lavenderDark),
                title: const Text('AI: Explain simply'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showAiResultSheet(
                    context,
                    title: 'Explain simply',
                    request: AiRequest(
                      tool: AiToolType.explainSimply,
                      text: m.text,
                    ),
                    onUseAsReply: useAsReply,
                  );
                },
              ),
            ],
            if (m.type == MessageType.image)
              ListTile(
                leading: const Icon(Icons.image_search_rounded,
                    color: AppColors.lavenderDark),
                title: const Text('AI: Describe image'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showAiResultSheet(
                    context,
                    title: 'Describe image',
                    request: AiRequest(
                      tool: AiToolType.describeImage,
                      filePath: m.mediaPath,
                      fileName: m.fileName ?? 'photo.jpg',
                    ),
                    onUseAsReply: useAsReply,
                  );
                },
              ),
            if (m.type == MessageType.document)
              ListTile(
                leading: const Icon(Icons.summarize_outlined,
                    color: AppColors.lavenderDark),
                title: const Text('AI: Summarize document'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showAiResultSheet(
                    context,
                    title: 'Summarize document',
                    request: AiRequest(
                      tool: AiToolType.summarizeDocument,
                      filePath: m.mediaPath,
                      fileName: m.fileName ?? 'document.pdf',
                    ),
                    onUseAsReply: useAsReply,
                  );
                },
              ),
            if (m.type == MessageType.voice)
              ListTile(
                leading: const Icon(Icons.graphic_eq_rounded,
                    color: AppColors.lavenderDark),
                title: const Text('AI: Transcribe'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showAiResultSheet(
                    context,
                    title: 'Voice transcript',
                    request: AiRequest(
                      tool: AiToolType.transcribeVoice,
                      filePath: m.mediaPath,
                      fileName: m.fileName ?? 'voice_note.m4a',
                    ),
                    onUseAsReply: useAsReply,
                    onResultReady: (t) =>
                        room.add(ChatTranscriptSaved(m.id, t)),
                  );
                },
              ),
          ],
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
            title: const Text('Delete', style: TextStyle(color: AppColors.error)),
            onTap: () {
              Navigator.pop(sheetContext);
              _confirmDelete(context, m);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

Future<void> _pickLanguageAndTranslate(
  BuildContext context,
  String text,
  ValueChanged<String> onUseAsReply,
) async {
  const langs = ['Tamil', 'Hindi', 'Telugu', 'Malayalam', 'English'];
  final picked = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              'Translate to...',
              style: Theme.of(ctx)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          for (final l in langs)
            ListTile(
              title: Text(l),
              onTap: () => Navigator.pop(ctx, l),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (picked != null && context.mounted) {
    await showAiResultSheet(
      context,
      title: 'Translation ($picked)',
      request: AiRequest(
        tool: AiToolType.translate,
        text: text,
        language: picked,
      ),
      onUseAsReply: onUseAsReply,
    );
  }
}

Future<void> _confirmDelete(BuildContext context, MessageEntity m) async {
  final room = context.read<ChatRoomBloc>();
  await showAdaptiveDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog.adaptive(
      title: const Text('Delete message?'),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            room.add(ChatMessageDeleted(m.id, forEveryone: false));
          },
          child: const Text('Delete for me'),
        ),
        // only my own messages can be deleted for everyone
        if (m.isMe && !m.isDeleted)
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              room.add(ChatMessageDeleted(m.id, forEveryone: true));
            },
            child: const Text('Delete for everyone'),
          ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
      ],
    ),
  );
}

/// Pick another chat and send this message there as "Forwarded".
Future<void> showForwardSheet(BuildContext context, MessageEntity m) {
  final room = context.read<ChatRoomBloc>();
  final chats = context
      .read<ChatListBloc>()
      .state
      .conversations
      .where((c) => c.id != m.conversationId)
      .toList();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text('Forward to...',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: chats.length,
              itemBuilder: (context, i) {
                final c = chats[i];
                return ListTile(
                  leading: AppAvatar(name: c.name, size: 42, isGroup: c.isGroup),
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    room.add(ChatMessageForwarded(m, c.id));
                    AppSnackBar.show(context, 'Forwarded to ${c.name}');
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
