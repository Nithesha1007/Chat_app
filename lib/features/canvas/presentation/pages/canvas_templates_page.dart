import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_templates.dart';
import 'package:namma_chat/features/canvas/presentation/bloc/canvas_list_bloc.dart';
import 'package:namma_chat/features/canvas/presentation/widgets/canvas_home_view.dart';

class CanvasTemplatesPage extends StatelessWidget {
  const CanvasTemplatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;

    return BlocListener<CanvasListBloc, CanvasListState>(
      listenWhen: (p, c) =>
          c.createdBoardId != null && p.createdBoardId != c.createdBoardId,
      listener: (context, state) {
        context.pushReplacement('/canvas/${state.createdBoardId}');
      },
      child: DarkHeaderScaffold(
        title: 'Canvas templates',
        showBack: true,
        body: ResponsiveCenter(
          maxWidth: 720,
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: CanvasTemplates.all.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final t = CanvasTemplates.all[i];
              return Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(18),
                  border:
                      Border.all(color: palette.border.withValues(alpha: 0.45)),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.lavenderLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(t.icon, color: AppColors.lavenderDark),
                  ),
                  title: Text(t.title,
                      style:
                          text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  subtitle: Text(t.subtitle,
                      style: TextStyle(color: palette.textSecondary)),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => showCreateCanvasSheet(
                    context,
                    initialTemplateId: t.id,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
