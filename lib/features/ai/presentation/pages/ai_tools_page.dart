import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/settings_tiles.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';

class _ToolMeta {
  const _ToolMeta(this.tool, this.icon, this.title, this.subtitle);
  final AiToolType tool;
  final IconData icon;
  final String title;
  final String subtitle;
}

const _tools = [
  _ToolMeta(AiToolType.rewrite, Icons.edit_note_rounded, 'Rewrite',
      'Change tone to formal, friendly, short or funny'),
  _ToolMeta(AiToolType.grammar, Icons.spellcheck_rounded, 'Fix grammar',
      'Clean up typos and punctuation'),
  _ToolMeta(AiToolType.translate, Icons.translate_rounded, 'Translate',
      'Translate to Tamil, Hindi, Telugu, Malayalam or English'),
  _ToolMeta(AiToolType.explainSimply, Icons.lightbulb_outline_rounded,
      'Explain simply', 'Turn complex text into plain English'),
  _ToolMeta(AiToolType.summarizeChat, Icons.summarize_outlined,
      'Summarize chat', 'Get 3 quick bullets from a conversation'),
  _ToolMeta(AiToolType.extractTasks, Icons.checklist_rounded, 'Extract tasks',
      'Find action items and reminders in a chat'),
  _ToolMeta(AiToolType.describeImage, Icons.image_search_rounded,
      'Describe image', 'Generate a quick description for a photo'),
  _ToolMeta(AiToolType.summarizeDocument, Icons.description_outlined,
      'Summarize document', 'Key takeaways from a PDF or file'),
  _ToolMeta(AiToolType.transcribeVoice, Icons.graphic_eq_rounded,
      'Transcribe voice', 'Turn an audio file into readable text'),
];

class AiToolsPage extends StatelessWidget {
  const AiToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final settingsCubit = context.read<SettingsCubit>();

    return DarkHeaderScaffold(
      title: 'AI Tools',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 720,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _tools.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: context.isCompact ? 2 : 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (context, i) {
                final t = _tools[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => context.push('/ai-tool/${t.tool.name}'),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: palette.border.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: AppColors.lavenderLight,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(t.icon, color: AppColors.lavenderDark),
                        ),
                        const Spacer(),
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          t.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: palette.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            BlocBuilder<SettingsCubit, SettingsEntity>(
              builder: (context, s) => SwitchTile(
                title: 'Smart replies',
                subtitle: 'Show quick AI reply chips above the chat input.',
                value: s.smartRepliesEnabled,
                onChanged: (v) =>
                    settingsCubit.update(s.copyWith(smartRepliesEnabled: v)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
