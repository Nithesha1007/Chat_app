import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/message_bubble.dart';
import 'package:namma_chat/core/widgets/message_input_bar.dart';
import 'package:namma_chat/features/ai/presentation/bloc/ai_bloc.dart';

class AiAssistantPage extends StatelessWidget {
  const AiAssistantPage({super.key});

  static const _suggestions = [
    'Summarize my chats',
    'Suggest a reply',
    'Translate to Tamil',
    'Explain BLoC simply',
  ];

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<AiBloc>();

    return DarkHeaderScaffold(
      title: 'AI Assistant',
      actions: [
        DarkHeaderButton(
          tooltip: 'AI Tools',
          icon: Icons.grid_view_rounded,
          onPressed: () => context.push('/ai-tools'),
        ),
        DarkHeaderButton(
          tooltip: 'Voice AI',
          icon: Icons.mic_rounded,
          onPressed: () => context.push('/voice-ai'),
        ),
        BlocBuilder<AiBloc, AiState>(
          buildWhen: (p, c) => p.messages.isEmpty != c.messages.isEmpty,
          builder: (context, state) => state.messages.isEmpty
              ? const SizedBox.shrink()
              : DarkHeaderButton(
                  tooltip: 'Clear chat',
                  icon: Icons.delete_sweep_outlined,
                  onPressed: () => bloc.add(const AiChatCleared()),
                ),
        ),
      ],
      body: ResponsiveCenter(
        maxWidth: 720,
        child: Column(
          children: [
            Expanded(
              child: BlocBuilder<AiBloc, AiState>(
                builder: (context, state) {
                  if (state.messages.isEmpty) {
                    return _Welcome(
                      suggestions: _suggestions,
                      onPick: (t) => bloc.add(AiPromptSent(t)),
                    );
                  }
                  // reversed list: first item = bottom of the screen
                  final items = [
                    if (state.isThinking) null, // typing bubble
                    ...state.messages.reversed,
                  ];
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final m = items[i];
                      if (m == null) return const _ThinkingBubble();
                      return MessageBubble(text: m.text, time: m.time, isMe: m.isUser);
                    },
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: context.isCompact ? 80 : 0),
              child: MessageInputBar(
                hint: 'Ask Namma AI anything',
                onSend: (t) => bloc.add(AiPromptSent(t)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.suggestions, required this.onPick});

  final List<String> suggestions;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? palette.surfaceAlt : AppColors.lavenderLight),
              child: const Icon(Icons.auto_awesome_rounded,
                  size: 42, color: AppColors.lavenderDark),
            ),
            const SizedBox(height: 18),
            Text('How can I help you?',
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Demo mode - real Gemini answers come in Phase 4.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: palette.textSecondary)),
            const SizedBox(height: 22),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final s in suggestions)
                  ActionChip(
                    label: Text(s),
                    backgroundColor: palette.surface,
                    side: BorderSide(color: palette.border.withValues(alpha: 0.5)),
                    onPressed: () => onPick(s),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: palette.border.withValues(alpha: 0.45)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.lavenderDark),
            ),
            SizedBox(width: 10),
            Text('Thinking...'),
          ],
        ),
      ),
    );
  }
}
