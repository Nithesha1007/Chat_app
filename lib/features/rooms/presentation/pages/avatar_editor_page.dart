import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/app_button.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/rooms/avatar_palette.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/usecases/room_usecases.dart';
import 'package:namma_chat/features/rooms/engine/avatar_painter.dart';
import 'package:namma_chat/injection_container.dart';

class AvatarEditorPage extends StatefulWidget {
  const AvatarEditorPage({super.key});

  @override
  State<AvatarEditorPage> createState() => _AvatarEditorPageState();
}

class _AvatarEditorPageState extends State<AvatarEditorPage>
    with TickerProviderStateMixin {
  late final AnimationController _breathCtrl;
  late final AnimationController _waveCtrl;
  AvatarConfig _config = const AvatarConfig();
  int _tab = 0; // 0 Skin, 1 Hair, 2 Outfit, 3 Accessory, 4 Expression
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _load();
  }

  Future<void> _load() async {
    final res = await sl<GetAvatar>()(NoParams());
    if (!mounted) return;
    res.fold((_) {}, (a) {
      if (a != null) setState(() => _config = a);
    });
  }

  void _update(AvatarConfig next) {
    setState(() => _config = next);
    _waveCtrl.forward(from: 0);
  }

  void _randomize() {
    final rng = math.Random();
    _update(
      AvatarConfig(
        skinIndex: rng.nextInt(AvatarPalette.skinTones.length),
        hairStyle: rng.nextInt(6),
        hairColorIndex: rng.nextInt(AvatarPalette.hairColors.length),
        outfitStyle: rng.nextInt(6),
        outfitColorIndex: rng.nextInt(AvatarPalette.outfitColors.length),
        accessory:
            AvatarAccessory.values[rng.nextInt(AvatarAccessory.values.length)],
        expression:
            AvatarExpression.values[rng.nextInt(AvatarExpression.values.length)],
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await sl<SaveAvatar>()(_config);
    if (!mounted) return;
    setState(() => _saving = false);
    context.pop(true);
  }

  @override
  void dispose() {
    _breathCtrl.dispose();
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const tabs = ['Skin', 'Hair', 'Outfit', 'Accessory', 'Expression'];
    return DarkHeaderScaffold(
      title: 'Customize avatar',
      showBack: true,
      actions: [
        DarkHeaderButton(
          icon: Icons.casino_outlined,
          tooltip: 'Randomize',
          onPressed: _randomize,
        ),
      ],
      body: ResponsiveCenter(
        maxWidth: 640,
        child: Column(
          children: [
            const SizedBox(height: 14),
            SizedBox(
              width: 210,
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    bottom: 14,
                    child: CustomPaint(
                      size: const Size(150, 74),
                      painter: _IsoTileGlowPainter(),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: Listenable.merge([_breathCtrl, _waveCtrl]),
                    builder: (_, __) => CustomPaint(
                      size: const Size(180, 180),
                      painter: AvatarPainter(
                        config: _config,
                        breath: _breathCtrl.value,
                        wave: _waveCtrl.value,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: List.generate(tabs.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tabs[i]),
                      selected: _tab == i,
                      onSelected: (_) => setState(() => _tab = i),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildTabContent(),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _randomize,
                        icon: const Icon(Icons.casino_outlined, size: 18),
                        label: const Text('Randomize'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: AppButton(
                        label: 'Save',
                        isLoading: _saving,
                        onPressed: _save,
                      ),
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

  Widget _buildTabContent() {
    switch (_tab) {
      case 0:
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: List.generate(
            AvatarPalette.skinTones.length,
            (i) => _Swatch(
              color: AvatarPalette.skinAt(i),
              selected: _config.skinIndex == i,
              onTap: () => _update(_config.copyWith(skinIndex: i)),
            ),
          ),
        );
      case 1:
        const hairNames = [
          'Bob',
          'Ponytail',
          'Twin buns',
          'Spiky',
          'Curly',
          'Long',
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Style', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                6,
                (i) => ChoiceChip(
                  label: Text(hairNames[i]),
                  selected: _config.hairStyle == i,
                  onSelected: (_) => _update(_config.copyWith(hairStyle: i)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Color', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: List.generate(
                AvatarPalette.hairColors.length,
                (i) => _Swatch(
                  color: AvatarPalette.hairAt(i),
                  selected: _config.hairColorIndex == i,
                  onTap: () => _update(_config.copyWith(hairColorIndex: i)),
                ),
              ),
            ),
          ],
        );
      case 2:
        const outfitNames = [
          'Hoodie',
          'Dress',
          'Shirt',
          'Overalls',
          'Sweater',
          'Kurta',
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Style', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                6,
                (i) => ChoiceChip(
                  label: Text(outfitNames[i]),
                  selected: _config.outfitStyle == i,
                  onSelected: (_) => _update(_config.copyWith(outfitStyle: i)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Color', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: List.generate(
                AvatarPalette.outfitColors.length,
                (i) => _Swatch(
                  color: AvatarPalette.outfitAt(i),
                  selected: _config.outfitColorIndex == i,
                  onTap: () => _update(_config.copyWith(outfitColorIndex: i)),
                ),
              ),
            ),
          ],
        );
      case 3:
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final a in AvatarAccessory.values)
              ChoiceChip(
                label: Text(a.name[0].toUpperCase() + a.name.substring(1)),
                selected: _config.accessory == a,
                onSelected: (_) => _update(_config.copyWith(accessory: a)),
              ),
          ],
        );
      default:
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in AvatarExpression.values)
              ChoiceChip(
                label: Text(e.name[0].toUpperCase() + e.name.substring(1)),
                selected: _config.expression == e,
                onSelected: (_) => _update(_config.copyWith(expression: e)),
              ),
          ],
        );
    }
  }
}

class _IsoTileGlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width * 0.5, 0)
      ..lineTo(size.width, size.height * 0.5)
      ..lineTo(size.width * 0.5, size.height)
      ..lineTo(0, size.height * 0.5)
      ..close();
    canvas.drawPath(
      p,
      Paint()..color = AppColors.lavenderLight.withValues(alpha: 0.75),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = AppColors.lavenderDark.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_IsoTileGlowPainter old) => false;
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.lavenderDark : AppColors.tan,
            width: selected ? 3.5 : 1.5,
          ),
        ),
        child: selected
            ? const Icon(Icons.check_rounded, color: AppColors.cream, size: 20)
            : null,
      ),
    );
  }
}
