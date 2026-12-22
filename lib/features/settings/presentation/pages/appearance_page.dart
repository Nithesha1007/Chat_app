import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/theme/bubble_colors.dart';
import 'package:namma_chat/core/theme/chat_wallpapers.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/core/widgets/message_bubble.dart';
import 'package:namma_chat/features/settings/domain/entities/settings_entity.dart';
import 'package:namma_chat/features/settings/presentation/cubit/settings_cubit.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    final text = Theme.of(context).textTheme;
    final brightness = Theme.of(context).brightness;
    final palette = context.palette;

    return DarkHeaderScaffold(
      title: 'Appearance',
      showBack: true,
      body: ResponsiveCenter(
        maxWidth: 560,
        child: BlocBuilder<SettingsCubit, SettingsEntity>(
          builder: (context, s) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Theme', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'system', label: Text('System')),
                  ButtonSegment(value: 'light', label: Text('Light')),
                  ButtonSegment(value: 'dark', label: Text('Dark')),
                ],
                selected: {s.themeMode},
                onSelectionChanged: (selected) =>
                    cubit.update(s.copyWith(themeMode: selected.first)),
              ),
              const SizedBox(height: 24),
              Text('Preview', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ChatWallpapers.colorAt(s.wallpaperIndex, brightness),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.border.withValues(alpha: 0.5)),
                ),
                child: Column(
                  children: [
                    MessageBubble(
                      text: 'Hi da, eppadi irukka?',
                      time: DateTime.now(),
                      isMe: false,
                    ),
                    MessageBubble(
                      text: 'Nalla irukken, nee?',
                      time: DateTime.now(),
                      isMe: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Text('Font size',
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text('${(s.fontScale * 100).round()}%',
                      style: text.titleSmall?.copyWith(color: AppColors.lavenderDark)),
                ],
              ),
              Slider.adaptive(
                value: s.fontScale,
                min: 0.85,
                max: 1.3,
                divisions: 9,
                activeColor: AppColors.lavenderDark,
                onChanged: (v) => cubit.update(s.copyWith(fontScale: v)),
              ),
              const SizedBox(height: 20),
              Text('Bubble color',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (var i = 0; i < BubbleColors.options.length; i++)
                    GestureDetector(
                      onTap: () => cubit.update(s.copyWith(bubbleColorIndex: i)),
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: BubbleColors.colorAt(i, brightness),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: s.bubbleColorIndex == i
                                    ? AppColors.lavenderDark
                                    : palette.border,
                                width: s.bubbleColorIndex == i ? 3 : 1.2,
                              ),
                            ),
                            child: s.bubbleColorIndex == i
                                ? Icon(Icons.check_rounded, color: palette.textPrimary)
                                : null,
                          ),
                          const SizedBox(height: 6),
                          Text(BubbleColors.options[i].name, style: text.labelSmall),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Chat wallpaper',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  for (var i = 0; i < ChatWallpapers.options.length; i++)
                    GestureDetector(
                      onTap: () => cubit.update(s.copyWith(wallpaperIndex: i)),
                      child: Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: ChatWallpapers.colorAt(i, brightness),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: s.wallpaperIndex == i
                                    ? AppColors.lavenderDark
                                    : palette.border,
                                width: s.wallpaperIndex == i ? 3 : 1.2,
                              ),
                            ),
                            child: s.wallpaperIndex == i
                                ? const Icon(Icons.check_rounded,
                                    color: AppColors.lavenderDark)
                                : null,
                          ),
                          const SizedBox(height: 6),
                          Text(ChatWallpapers.options[i].name, style: text.labelSmall),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
