import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';

class SmartReplyBar extends StatelessWidget {
  const SmartReplyBar({
    super.key,
    required this.suggestions,
    required this.onPick,
    required this.onDismiss,
  });

  final List<String> suggestions;
  final ValueChanged<String> onPick;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      height: 44,
      padding: const EdgeInsets.only(left: 12, right: 6),
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            size: 16,
            color: AppColors.lavenderDark,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => ActionChip(
                label: Text(
                  suggestions[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    color: palette.textPrimary,
                  ),
                ),
                backgroundColor: AppColors.lavenderLight,
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                onPressed: () => onPick(suggestions[i]),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Hide suggestions',
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: palette.textSecondary,
            ),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}
