import 'package:flutter/material.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/floating_pill_nav.dart';

class NavDestination {
  const NavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badge = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// number shown on the icon (0 = nothing)
  final int badge;
}

Widget _badged(NavDestination d, IconData icon) => Badge(
      isLabelVisible: d.badge > 0,
      backgroundColor: AppColors.lavender,
      textColor: AppColors.ink,
      label: Text(d.badge > 99 ? '99+' : '${d.badge}'),
      child: Icon(icon),
    );

/// Phone  -> floating dark pill nav
/// Tablet -> dark navigation rail
/// Desktop/web -> extended dark navigation rail with labels
class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.body,
  });

  final List<NavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final size = context.screenSize;

    if (size == ScreenSize.compact) {
      return Scaffold(
        extendBody: true,
        body: body,
        bottomNavigationBar: FloatingPillNav(
          destinations: destinations,
          selectedIndex: selectedIndex,
          onSelected: onSelected,
        ),
      );
    }

    final extended = size == ScreenSize.expanded;
    return Scaffold(
      body: Row(
        children: [
          Container(
            color: AppColors.ink,
            child: SafeArea(
              child: NavigationRail(
                backgroundColor: AppColors.ink,
                indicatorColor: AppColors.cream.withValues(alpha: 0.14),
                selectedIconTheme: const IconThemeData(color: AppColors.lavender),
                unselectedIconTheme:
                    IconThemeData(color: AppColors.cream.withValues(alpha: 0.7)),
                selectedLabelTextStyle: const TextStyle(
                  color: AppColors.lavender,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelTextStyle: TextStyle(
                  color: AppColors.cream.withValues(alpha: 0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                extended: extended,
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelected,
                labelType: extended ? null : NavigationRailLabelType.all,
                destinations: [
                  for (final d in destinations)
                    NavigationRailDestination(
                      icon: _badged(d, d.icon),
                      selectedIcon: _badged(d, d.selectedIcon),
                      label: Text(d.label),
                    ),
                ],
              ),
            ),
          ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
