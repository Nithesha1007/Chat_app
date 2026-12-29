import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/config/feature_flags.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';
import 'package:namma_chat/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:namma_chat/features/canvas/presentation/widgets/canvas_home_view.dart';
import 'package:namma_chat/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:namma_chat/features/puzzles/presentation/widgets/puzzle_history_view.dart';
import 'package:namma_chat/features/rooms/presentation/widgets/rooms_home_view.dart';
import 'package:namma_chat/features/spaces/presentation/widgets/spaces_widgets.dart';

class SpacesSection {
  const SpacesSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.builder,
    required this.isEnabled,
  });

  final String id;
  final String title;
  final IconData icon;
  final WidgetBuilder builder;
  final bool isEnabled;
}

class SpacesRegistry {
  SpacesRegistry._();

  static final List<SpacesSection> sections = [
    SpacesSection(
      id: 'canvas',
      title: 'Canvas',
      icon: Icons.draw_outlined,
      isEnabled: FeatureFlags.canvas,
      builder: (_) => const CanvasHomeView(key: PageStorageKey('spaces_canvas')),
    ),
    SpacesSection(
      id: 'rooms',
      title: 'Rooms',
      icon: Icons.meeting_room_outlined,
      isEnabled: FeatureFlags.rooms,
      builder: (_) => const RoomsHomeView(key: PageStorageKey('spaces_rooms')),
    ),
    SpacesSection(
      id: 'puzzles',
      title: 'Puzzles',
      icon: Icons.extension_outlined,
      isEnabled: FeatureFlags.puzzles,
      builder: (_) =>
          const PuzzleHistoryView(key: PageStorageKey('spaces_puzzles')),
    ),
  ];

  static List<SpacesSection> get enabled =>
      sections.where((s) => s.isEnabled).toList();
}

class SpacesPage extends StatefulWidget {
  const SpacesPage({super.key, this.onOpenProfile});
  final VoidCallback? onOpenProfile;

  @override
  State<SpacesPage> createState() => _SpacesPageState();
}

class _SpacesPageState extends State<SpacesPage> {
  String? _selectedId;
  bool _fabVisible = true;

  @override
  Widget build(BuildContext context) {
    final enabled = SpacesRegistry.enabled;
    final selected = enabled.where((s) => s.id == _selectedId).firstOrNull ??
        enabled.firstOrNull;
    final selectedIndex =
        selected == null ? 0 : enabled.indexOf(selected).clamp(0, enabled.length - 1);

    final unreadCount = context.select<NotificationsBloc, int>(
      (b) => b.state.items.where((n) => !n.isRead).length,
    );
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return DarkHeaderScaffold(
      title: 'Spaces',
      subtitle: 'Create together',
      headerBackground: const CustomPaint(painter: SpacesWaveHeaderPainter()),
      actions: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            DarkHeaderButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              onPressed: () => context.push('/activity'),
            ),
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.ink, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        GestureDetector(
          onTap: widget.onOpenProfile,
          child: AppAvatar(
            name: user?.name ?? 'You',
            imagePath: user?.photoPath,
            size: 44,
          ),
        ),
      ],
      floatingActionButton: selected == null
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: context.isCompact ? 96 : 16),
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 200),
                offset: _fabVisible ? Offset.zero : const Offset(0, 2),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _fabVisible ? 1 : 0,
                  child: FloatingActionButton.extended(
                    heroTag: 'spaces_fab_${selected.id}',
                    backgroundColor: AppColors.lavenderDark,
                    foregroundColor: AppColors.cream,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(_fabLabel(selected.id)),
                    onPressed: () => _onFabPressed(context, selected.id),
                  ),
                ),
              ),
            ),
      body: ResponsiveCenter(
        maxWidth: 720,
        child: enabled.isEmpty || selected == null
            ? const EmptyState(
                icon: Icons.workspaces_outline,
                title: 'Spaces coming soon',
                message:
                    'Collaborative canvases, rooms and puzzles will appear here.',
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: SpacesTabBar(
                      items: [
                        for (final s in enabled)
                          SpacesTabItem(id: s.id, title: s.title, icon: s.icon),
                      ],
                      selectedId: selected.id,
                      onChanged: (id) => setState(() {
                        _selectedId = id;
                        _fabVisible = true;
                      }),
                    ),
                  ),
                  Expanded(
                    child: NotificationListener<UserScrollNotification>(
                      onNotification: (n) {
                        if (n.direction == ScrollDirection.reverse && _fabVisible) {
                          setState(() => _fabVisible = false);
                        } else if (n.direction == ScrollDirection.forward &&
                            !_fabVisible) {
                          setState(() => _fabVisible = true);
                        }
                        return false;
                      },
                      child: IndexedStack(
                        index: selectedIndex,
                        children: [
                          for (int i = 0; i < enabled.length; i++)
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 200),
                              opacity: i == selectedIndex ? 1 : 0,
                              child: enabled[i].builder(context),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  String _fabLabel(String id) => switch (id) {
        'canvas' => 'New canvas',
        'rooms' => 'Create room',
        _ => 'Create puzzle',
      };

  Future<void> _onFabPressed(BuildContext context, String id) async {
    switch (id) {
      case 'canvas':
        showCreateCanvasSheet(context);
      case 'rooms':
        await context.push('/rooms/create');
      case 'puzzles':
        await showPuzzleChatPicker(context);
    }
  }
}
