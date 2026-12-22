import 'package:flutter/material.dart';
import 'package:namma_chat/core/config/feature_flags.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/empty_state.dart';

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
      builder: (_) => const SizedBox.shrink(),
    ),
    SpacesSection(
      id: 'rooms',
      title: 'Rooms',
      icon: Icons.meeting_room_outlined,
      isEnabled: FeatureFlags.rooms,
      builder: (_) => const SizedBox.shrink(),
    ),
    SpacesSection(
      id: 'puzzles',
      title: 'Puzzles',
      icon: Icons.extension_outlined,
      isEnabled: FeatureFlags.puzzles,
      builder: (_) => const SizedBox.shrink(),
    ),
  ];

  static List<SpacesSection> get enabled =>
      sections.where((s) => s.isEnabled).toList();
}

class SpacesPage extends StatefulWidget {
  const SpacesPage({super.key});

  @override
  State<SpacesPage> createState() => _SpacesPageState();
}

class _SpacesPageState extends State<SpacesPage> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final enabled = SpacesRegistry.enabled;
    final selected = enabled.where((s) => s.id == _selectedId).firstOrNull ??
        enabled.firstOrNull;

    return DarkHeaderScaffold(
      title: 'Spaces',
      subtitle: 'Create together',
      body: ResponsiveCenter(
        maxWidth: 720,
        child: enabled.isEmpty || selected == null
            ? const EmptyState(
                icon: Icons.workspaces_outline,
                title: 'Spaces coming soon',
                message: 'Collaborative canvases, rooms and puzzles will appear here.',
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: SegmentedButton<String>(
                      segments: [
                        for (final s in enabled)
                          ButtonSegment(
                            value: s.id,
                            icon: Icon(s.icon, size: 18),
                            label: Text(s.title),
                          ),
                      ],
                      selected: {selected.id},
                      onSelectionChanged: (val) =>
                          setState(() => _selectedId = val.first),
                    ),
                  ),
                  Expanded(child: selected.builder(context)),
                ],
              ),
      ),
    );
  }
}
