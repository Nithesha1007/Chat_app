import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/repositories/room_repository.dart';
import 'package:namma_chat/features/rooms/presentation/rooms_palette.dart';
import 'package:namma_chat/injection_container.dart';

class RoomSettingsPage extends StatefulWidget {
  const RoomSettingsPage({super.key, required this.roomId});
  final String roomId;

  @override
  State<RoomSettingsPage> createState() => _RoomSettingsPageState();
}

class _RoomSettingsPageState extends State<RoomSettingsPage> {
  final _repo = sl<RoomRepository>();
  RoomEntity? _room;
  bool _loading = true;
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  RoomPrivacy _privacy = RoomPrivacy.public;
  RoomLighting _lighting = RoomLighting.day;
  int _theme = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final res = await _repo.getRoom(widget.roomId);
    if (!mounted) return;
    res.fold(
      (_) => setState(() => _loading = false),
      (r) {
        if (r != null) {
          _nameCtrl.text = r.name;
          _descCtrl.text = r.description;
          _privacy = r.privacy;
          _lighting = r.lighting;
          _theme = r.themeIndex;
        }
        setState(() {
          _room = r;
          _loading = false;
        });
      },
    );
  }

  Future<void> _save() async {
    final room = _room;
    if (room == null) return;
    final next = room.copyWith(
      name: _nameCtrl.text.trim().isEmpty ? room.name : _nameCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      privacy: _privacy,
      lighting: _lighting,
      themeIndex: _theme,
    );
    final res = await _repo.updateRoom(next);
    if (!mounted) return;
    res.fold(
      (f) => AppSnackBar.show(context, f.message, isError: true),
      (saved) {
        AppSnackBar.show(context, 'Room settings saved');
        context.pop(saved);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    if (_loading || room == null) {
      return const DarkHeaderScaffold(
        title: 'Room settings',
        showBack: true,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final p = context.palette;
    final canManage = room.canManage('me');
    final isOwner = room.roleOf('me') == RoomRole.owner;

    return DarkHeaderScaffold(
      title: 'Room settings',
      subtitle: room.name,
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
              controller: _nameCtrl,
              enabled: canManage,
              decoration: const InputDecoration(labelText: 'Room name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              enabled: canManage,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                title: Text('Invite code: ${room.inviteCode}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: IconButton(
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: room.inviteCode));
                    AppSnackBar.show(context, 'Invite code copied');
                  },
                ),
              ),
            ),
            if (canManage) ...[
              const SizedBox(height: 16),
              const Text('Privacy',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final pr in const [
                    (RoomPrivacy.public, 'Public'),
                    (RoomPrivacy.private, 'Private'),
                    (RoomPrivacy.inviteOnly, 'Invite only'),
                  ])
                    ChoiceChip(
                      label: Text(pr.$2),
                      selected: _privacy == pr.$1,
                      onSelected: (_) => setState(() => _privacy = pr.$1),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Lighting',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final l in RoomLighting.values)
                    ChoiceChip(
                      label: Text(l.name),
                      selected: _lighting == l,
                      onSelected: (_) => setState(() => _lighting = l),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Theme',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(
                  RoomsPalette.themes.length,
                  (i) => ChoiceChip(
                    label: Text(RoomsPalette.themes[i].name),
                    selected: _theme == i,
                    onSelected: (_) => setState(() => _theme = i),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              AppButton(label: 'Save settings', onPressed: _save),
            ],
            if (isOwner) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () async {
                  await _repo.deleteRoom(room.id);
                  if (context.mounted) {
                    context.pop('deleted');
                  }
                },
                icon: Icon(Icons.delete_outline, color: p.danger),
                label: Text('Delete room', style: TextStyle(color: p.danger)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
