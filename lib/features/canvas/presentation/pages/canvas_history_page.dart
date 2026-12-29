import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/core/utils/date_formatter.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/usecases/canvas_usecases.dart';
import 'package:namma_chat/injection_container.dart';

class CanvasHistoryPage extends StatefulWidget {
  const CanvasHistoryPage({super.key, required this.boardId});
  final String boardId;

  @override
  State<CanvasHistoryPage> createState() => _CanvasHistoryPageState();
}

class _CanvasHistoryPageState extends State<CanvasHistoryPage> {
  bool _loading = true;
  List<CanvasVersion> _versions = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await sl<GetVersions>()(IdParams(widget.boardId));
    if (!mounted) return;
    setState(() {
      _loading = false;
      _versions = res.fold((_) => const [], (v) => v);
    });
  }

  Future<void> _restore(CanvasVersion v) async {
    final res = await sl<RestoreVersion>()(
      RestoreVersionParams(widget.boardId, v.id),
    );
    if (!mounted) return;
    res.fold(
      (f) => AppSnackBar.show(context, f.message, isError: true),
      (_) {
        AppSnackBar.show(context, 'Version restored');
        context.pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return DarkHeaderScaffold(
      title: 'Version history',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 640,
        child: _loading
            ? const Center(child: CircularProgressIndicator.adaptive())
            : _versions.isEmpty
                ? const EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No versions yet',
                    message: 'Snapshots are saved every 5 minutes or on exit.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: _versions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final v = _versions[i];
                      return Container(
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: palette.border.withValues(alpha: 0.45),
                          ),
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.lavenderLight,
                            child: Icon(Icons.history_rounded,
                                color: AppColors.lavenderDark),
                          ),
                          title: Text(
                            '${DateFormatter.dayLabel(v.createdAt)}, ${DateFormatter.clock(v.createdAt)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                            ),
                            onPressed: () => _restore(v),
                            child: const Text('Restore'),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
