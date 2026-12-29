import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';

class DarkHeaderButton extends StatelessWidget {
  const DarkHeaderButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.badge = 0,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final child = InkWell(
      onTap: onPressed,
      customBorder: const CircleBorder(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.cream.withValues(alpha: 0.10),
        ),
        child: Center(
          child: Badge(
            isLabelVisible: badge > 0,
            backgroundColor: AppColors.lavender,
            textColor: AppColors.ink,
            label: Text(badge > 99 ? '99+' : '$badge'),
            child: Icon(icon, color: AppColors.cream, size: 22),
          ),
        ),
      ),
    );
    return tooltip == null ? child : Tooltip(message: tooltip!, child: child);
  }
}

class DarkHeaderBackButton extends StatelessWidget {
  const DarkHeaderBackButton({super.key, this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DarkHeaderButton(
      tooltip: 'Back',
      icon: Icons.arrow_back_rounded,
      onPressed: onPressed ?? () => context.pop(),
    );
  }
}

class DarkHeaderScaffold extends StatelessWidget {
  const DarkHeaderScaffold({
    super.key,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.leading,
    this.actions = const [],
    this.bottomHeader,
    required this.body,
    this.floatingActionButton,
    this.showHandle = false,
    this.showBack = false,
    this.sheetColor,
    this.headerVerticalPadding = 14,
    this.headerBackground,
  });

  final String? title;
  final Widget? titleWidget;
  final String? subtitle;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? bottomHeader;
  final Widget body;
  final Widget? floatingActionButton;
  final bool showHandle;
  final bool showBack;
  final Color? sheetColor;
  final double headerVerticalPadding;
  final Widget? headerBackground;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = Theme.of(context).textTheme;
    final effectiveLeading =
        leading ?? (showBack ? const DarkHeaderBackButton() : null);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: palette.background,
        floatingActionButton: floatingActionButton,
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.ink,
              child: Stack(
                children: [
                  if (headerBackground != null)
                    Positioned.fill(child: headerBackground!),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        headerVerticalPadding,
                        20,
                        headerVerticalPadding,
                      ),
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          if (effectiveLeading != null) ...[
                            effectiveLeading,
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: titleWidget ??
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (subtitle != null)
                                      Text(
                                        subtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.bodySmall?.copyWith(
                                          fontSize: 13,
                                          color: AppColors.cream
                                              .withValues(alpha: 0.65),
                                        ),
                                      ),
                                    if (title != null)
                                      Text(
                                        title!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.headlineSmall?.copyWith(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.cream,
                                        ),
                                      ),
                                  ],
                                ),
                          ),
                          if (actions.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            for (var i = 0; i < actions.length; i++) ...[
                              if (i > 0) const SizedBox(width: 8),
                              actions[i],
                            ],
                          ],
                        ],
                      ),
                      if (bottomHeader != null) ...[
                        const SizedBox(height: 14),
                        bottomHeader!,
                      ],
                    ],
                  ),
                ),
              ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Container(height: 32, color: AppColors.ink),
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: sheetColor ?? palette.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        if (showHandle)
                          Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 4),
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: AppColors.tan.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        Expanded(child: body),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
