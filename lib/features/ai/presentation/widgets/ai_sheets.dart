import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/presentation/cubit/ai_tools_cubit.dart';
import 'package:namma_chat/injection_container.dart';

Future<void> showAiResultSheet(
  BuildContext context, {
  required String title,
  required AiRequest request,
  ValueChanged<String>? onUseAsReply,
  ValueChanged<String>? onResultReady,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetCtx) => BlocProvider(
      create: (_) => sl<AiToolsCubit>()..run(request),
      child: _AiResultSheetBody(
        title: title,
        request: request,
        onUseAsReply: onUseAsReply,
        onResultReady: onResultReady,
      ),
    ),
  );
}

class _AiResultSheetBody extends StatefulWidget {
  const _AiResultSheetBody({
    required this.title,
    required this.request,
    this.onUseAsReply,
    this.onResultReady,
  });

  final String title;
  final AiRequest request;
  final ValueChanged<String>? onUseAsReply;
  final ValueChanged<String>? onResultReady;

  @override
  State<_AiResultSheetBody> createState() => _AiResultSheetBodyState();
}

class _AiResultSheetBodyState extends State<_AiResultSheetBody> {
  final Set<int> _checkedTasks = {};

  String _flatten(AiResult r) {
    if (r.tasks.isNotEmpty) {
      return r.tasks
          .map((t) => t.due == null ? '• ${t.title}' : '• ${t.title} (${t.due})')
          .join('\n');
    }
    if (r.items.isNotEmpty) {
      return r.items.map((e) => '• $e').join('\n');
    }
    return r.text ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: BlocConsumer<AiToolsCubit, AiToolsState>(
          listener: (context, state) {
            if (state.status == AiToolsStatus.success && state.result != null) {
              final flat = _flatten(state.result!);
              if (flat.isNotEmpty) widget.onResultReady?.call(flat);
            }
          },
          builder: (context, state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.auto_awesome_rounded,
                        color: AppColors.lavenderDark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: text.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (state.status == AiToolsStatus.loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  )
                else if (state.status == AiToolsStatus.failure)
                  Text(
                    state.errorMessage ?? 'Could not run AI tool.',
                    style: TextStyle(color: palette.danger),
                  )
                else if (state.result != null) ...[
                  if (state.result!.tasks.isNotEmpty)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 260),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: state.result!.tasks.length,
                        itemBuilder: (_, i) {
                          final task = state.result!.tasks[i];
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: _checkedTasks.contains(i),
                            activeColor: AppColors.lavenderDark,
                            onChanged: (v) => setState(() {
                              v == true
                                  ? _checkedTasks.add(i)
                                  : _checkedTasks.remove(i);
                            }),
                            title: Text(task.title),
                            subtitle: task.due == null ? null : Text(task.due!),
                          );
                        },
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: SelectableText(
                        _flatten(state.result!),
                        style: text.bodyLarge?.copyWith(height: 1.4),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: Text(state.result!.tasks.isNotEmpty
                              ? 'Copy all'
                              : 'Copy'),
                          onPressed: () async {
                            await Clipboard.setData(
                                ClipboardData(text: _flatten(state.result!)));
                            if (context.mounted) {
                              AppSnackBar.show(context, 'Copied');
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Try again'),
                          onPressed: () => context
                              .read<AiToolsCubit>()
                              .run(widget.request),
                        ),
                      ),
                    ],
                  ),
                  if (widget.onUseAsReply != null) ...[
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Use as reply',
                      icon: Icons.reply_rounded,
                      onPressed: () {
                        final flat = _flatten(state.result!);
                        Navigator.pop(context);
                        widget.onUseAsReply!(flat);
                      },
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<void> showImproveMessageSheet(
  BuildContext context, {
  required String text,
  required ValueChanged<String> onUse,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (sheetCtx) => BlocProvider(
      create: (_) => sl<AiToolsCubit>()
        ..run(AiRequest(tool: AiToolType.rewrite, text: text, tone: 'Friendly')),
      child: _ImproveMessageBody(originalText: text, onUse: onUse),
    ),
  );
}

class _ImproveMessageBody extends StatefulWidget {
  const _ImproveMessageBody({
    required this.originalText,
    required this.onUse,
  });

  final String originalText;
  final ValueChanged<String> onUse;

  @override
  State<_ImproveMessageBody> createState() => _ImproveMessageBodyState();
}

class _ImproveMessageBodyState extends State<_ImproveMessageBody> {
  static const _tones = ['Formal', 'Friendly', 'Short', 'Polite', 'Funny'];
  static const _langs = ['Tamil', 'Hindi', 'Telugu', 'Malayalam', 'English'];

  String _selectedLabel = 'Friendly';
  late AiRequest _lastRequest = AiRequest(
    tool: AiToolType.rewrite,
    text: widget.originalText,
    tone: 'Friendly',
  );

  void _run(String label, AiRequest req) {
    setState(() {
      _selectedLabel = label;
      _lastRequest = req;
    });
    context.read<AiToolsCubit>().run(req);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: AppColors.lavenderDark),
                const SizedBox(width: 8),
                Text(
                  'Improve my message',
                  style: textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _tones)
                  ChoiceChip(
                    label: Text(t),
                    selected: _selectedLabel == t,
                    onSelected: (_) => _run(
                      t,
                      AiRequest(
                        tool: AiToolType.rewrite,
                        text: widget.originalText,
                        tone: t,
                      ),
                    ),
                  ),
                ChoiceChip(
                  label: const Text('Fix grammar'),
                  selected: _selectedLabel == 'Fix grammar',
                  onSelected: (_) => _run(
                    'Fix grammar',
                    AiRequest(
                      tool: AiToolType.grammar,
                      text: widget.originalText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Translate',
              style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final lang in _langs)
                  ChoiceChip(
                    label: Text(lang),
                    selected: _selectedLabel == lang,
                    onSelected: (_) => _run(
                      lang,
                      AiRequest(
                        tool: AiToolType.translate,
                        text: widget.originalText,
                        language: lang,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            BlocBuilder<AiToolsCubit, AiToolsState>(
              builder: (context, state) {
                if (state.status == AiToolsStatus.loading) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: CircularProgressIndicator.adaptive()),
                  );
                }
                final output = state.result?.text ?? '';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: SelectableText(
                        output,
                        style: textTheme.bodyLarge?.copyWith(height: 1.35),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            label: const Text('Copy'),
                            onPressed: output.isEmpty
                                ? null
                                : () async {
                                    await Clipboard.setData(
                                        ClipboardData(text: output));
                                    if (context.mounted) {
                                      AppSnackBar.show(context, 'Copied');
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Try again'),
                            onPressed: () =>
                                context.read<AiToolsCubit>().run(_lastRequest),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      label: 'Use this',
                      onPressed: output.isEmpty
                          ? null
                          : () {
                              Navigator.pop(context);
                              widget.onUse(output);
                            },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
