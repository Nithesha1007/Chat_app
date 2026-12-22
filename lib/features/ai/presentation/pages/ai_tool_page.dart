import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/presentation/cubit/ai_tools_cubit.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_list_bloc.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';
import 'package:share_plus/share_plus.dart';

class AiToolPage extends StatefulWidget {
  const AiToolPage({super.key, required this.tool});
  final AiToolType tool;

  @override
  State<AiToolPage> createState() => _AiToolPageState();
}

class _AiToolPageState extends State<AiToolPage> {
  final _textCtrl = TextEditingController();
  String _tone = 'Friendly';
  String _language = 'Tamil';
  ConversationEntity? _selectedChat;
  String? _filePath;
  String? _fileName;

  static const _tones = ['Formal', 'Friendly', 'Short', 'Polite', 'Funny'];
  static const _langs = ['Tamil', 'Hindi', 'Telugu', 'Malayalam', 'English'];

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  String get _title => switch (widget.tool) {
        AiToolType.smartReply => 'Smart reply',
        AiToolType.rewrite => 'Rewrite',
        AiToolType.grammar => 'Fix grammar',
        AiToolType.translate => 'Translate',
        AiToolType.explainSimply => 'Explain simply',
        AiToolType.summarizeChat => 'Summarize chat',
        AiToolType.extractTasks => 'Extract tasks',
        AiToolType.describeImage => 'Describe image',
        AiToolType.summarizeDocument => 'Summarize document',
        AiToolType.transcribeVoice => 'Transcribe voice',
      };

  bool get _needsChat =>
      widget.tool == AiToolType.summarizeChat ||
      widget.tool == AiToolType.extractTasks;

  bool get _needsFile =>
      widget.tool == AiToolType.describeImage ||
      widget.tool == AiToolType.summarizeDocument ||
      widget.tool == AiToolType.transcribeVoice;

  Future<void> _pickFile() async {
    if (kIsWeb) {
      AppSnackBar.show(context, 'File picking works on mobile/desktop');
      return;
    }
    try {
      sl<AppLockCubit>().ignoreNextResume();
      if (widget.tool == AiToolType.describeImage) {
        final picked =
            await ImagePicker().pickImage(source: ImageSource.gallery);
        if (picked == null || !mounted) return;
        final saved = await MediaStorage.saveCopy(picked.path);
        setState(() {
          _filePath = saved;
          _fileName = picked.name;
        });
      } else {
        final picked = await FilePicker.pickFile(
          type: widget.tool == AiToolType.transcribeVoice
              ? FileType.audio
              : FileType.any,
        );
        if (picked == null || picked.path == null || !mounted) return;
        final saved = await MediaStorage.saveCopy(picked.path!);
        setState(() {
          _filePath = saved;
          _fileName = picked.name;
        });
      }
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(context, 'Could not pick file', isError: true);
      }
    }
  }

  void _run() {
    FocusScope.of(context).unfocus();
    final cubit = context.read<AiToolsCubit>();
    if (_needsChat) {
      if (_selectedChat == null) {
        AppSnackBar.show(context, 'Please pick a chat first', isError: true);
        return;
      }
      cubit.run(AiRequest(
        tool: widget.tool,
        chatLines: [
          AiChatLine(
            sender: _selectedChat!.name,
            text: _selectedChat!.lastMessage,
            time: _selectedChat!.lastMessageTime,
          ),
        ],
      ));
      return;
    }
    if (_needsFile) {
      if (_filePath == null) {
        AppSnackBar.show(context, 'Please choose a file first', isError: true);
        return;
      }
      cubit.run(AiRequest(
        tool: widget.tool,
        filePath: _filePath,
        fileName: _fileName,
      ));
      return;
    }
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      AppSnackBar.show(context, 'Please enter some text', isError: true);
      return;
    }
    cubit.run(AiRequest(
      tool: widget.tool,
      text: text,
      tone: widget.tool == AiToolType.rewrite ? _tone : null,
      language: widget.tool == AiToolType.translate ? _language : null,
    ));
  }

  String _flatten(AiResult r) {
    if (r.tasks.isNotEmpty) {
      return r.tasks
          .map((t) => t.due == null ? '• ${t.title}' : '• ${t.title} (${t.due})')
          .join('\n');
    }
    if (r.items.isNotEmpty) return r.items.map((e) => '• $e').join('\n');
    return r.text ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final chats = context.watch<ChatListBloc>().state.conversations;

    return DarkHeaderScaffold(
      title: _title,
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (_needsChat) ...[
              Text('Pick a chat',
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (chats.isEmpty)
                const Text('No chats available.')
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: chats.length,
                    itemBuilder: (_, i) {
                      final c = chats[i];
                      final selected = _selectedChat?.id == c.id;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        selected: selected,
                        selectedTileColor:
                            AppColors.lavender.withValues(alpha: 0.16),
                        leading: AppAvatar(name: c.name, size: 40),
                        title: Text(c.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(c.lastMessage,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () => setState(() => _selectedChat = c),
                      );
                    },
                  ),
                ),
            ] else if (_needsFile) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: palette.border.withValues(alpha: 0.45)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.attach_file_rounded,
                        color: AppColors.lavenderDark),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _fileName ?? 'No file selected',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: _pickFile,
                      child: Text(_fileName == null ? 'Choose' : 'Change'),
                    ),
                  ],
                ),
              ),
            ] else ...[
              TextField(
                controller: _textCtrl,
                minLines: 4,
                maxLines: 7,
                decoration: const InputDecoration(
                  hintText: 'Enter or paste text here...',
                ),
              ),
            ],
            if (widget.tool == AiToolType.rewrite) ...[
              const SizedBox(height: 14),
              Text('Tone',
                  style:
                      text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in _tones)
                    ChoiceChip(
                      label: Text(t),
                      selected: _tone == t,
                      onSelected: (_) => setState(() => _tone = t),
                    ),
                ],
              ),
            ],
            if (widget.tool == AiToolType.translate) ...[
              const SizedBox(height: 14),
              Text('Language',
                  style:
                      text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final l in _langs)
                    ChoiceChip(
                      label: Text(l),
                      selected: _language == l,
                      onSelected: (_) => setState(() => _language = l),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            BlocBuilder<AiToolsCubit, AiToolsState>(
              builder: (context, state) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppButton(
                    label: 'Run',
                    icon: Icons.auto_awesome_rounded,
                    isLoading: state.status == AiToolsStatus.loading,
                    onPressed: _run,
                  ),
                  if (state.status == AiToolsStatus.failure) ...[
                    const SizedBox(height: 14),
                    Text(
                      state.errorMessage ?? 'Something went wrong.',
                      style: TextStyle(color: palette.danger),
                    ),
                  ],
                  if (state.status == AiToolsStatus.success &&
                      state.result != null) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Result',
                              style: text.labelLarge?.copyWith(
                                color: AppColors.lavenderDark,
                                fontWeight: FontWeight.w700,
                              )),
                          const SizedBox(height: 8),
                          SelectableText(
                            _flatten(state.result!),
                            style: text.bodyLarge?.copyWith(height: 1.4),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                ),
                                icon: const Icon(Icons.copy_rounded, size: 18),
                                label: const Text('Copy'),
                                onPressed: () async {
                                  await Clipboard.setData(ClipboardData(
                                      text: _flatten(state.result!)));
                                  if (context.mounted) {
                                    AppSnackBar.show(context, 'Copied');
                                  }
                                },
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                ),
                                icon: const Icon(Icons.share_outlined, size: 18),
                                label: const Text('Share'),
                                onPressed: () async {
                                  try {
                                    sl<AppLockCubit>().ignoreNextResume();
                                    await SharePlus.instance.share(
                                      ShareParams(
                                          text: _flatten(state.result!)),
                                    );
                                  } catch (_) {}
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
