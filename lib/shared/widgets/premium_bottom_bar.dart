import '../../shared/style/workspace_palette.dart';
import 'package:flutter/material.dart';
import '../../shared/style/app_colors.dart';
import '../utils/responsive_util.dart';

/// Shared mobile navigation bar used across the main storefront flow.
///
/// This widget keeps the app's bottom navigation consistent across Home,
/// Cart, and Profile screens while still supporting optional badges.
class PremiumBottomBar extends StatelessWidget {
  /// Currently selected tab index.
  final int selectedIndex;

  /// Called when user taps a navigation item.
  final ValueChanged<int> onTap;

  /// Navigation entries displayed in the bar.
  final List<BottomBarItem> items;

  const PremiumBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    // Keep the nav centered on wide layouts, but allow it to stretch fully
    // on smaller screens so it feels like a native mobile bottom bar.
    final isDesktop = ResponsiveUtil.isDesktop(context);
    final navMaxWidth = ResponsiveUtil.maxContentWidth(context);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 0),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isDesktop ? navMaxWidth : double.infinity,
          ),
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            decoration: WorkspacePalette.panel(context, radius: 22),
            child: ClipRRect(
              // Rounded corners keep the bar consistent with the app's premium
              // storefront design while preserving the Material navigation feel.
              borderRadius: BorderRadius.circular(22),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  backgroundColor: AppColors.white,
                  height: 70,
                  indicatorColor: AppColors.primary2.withValues(alpha: 0.14),
                  elevation: 0,
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final isSelected = states.contains(WidgetState.selected);
                    return TextStyle(
                      fontSize: 11,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary2
                          : WorkspacePalette.muted(context, AppColors.black2),
                    );
                  }),
                ),
                child: NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onTap,
                  // Build each nav destination using the same item model so the
                  // icon, label, and optional badge behave uniformly.
                  destinations: items.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;
                    final isSelected = index == selectedIndex;

                    return NavigationDestination(
                      icon: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary2.withValues(alpha: 0.08)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              item.icon,
                              size: 22,
                              color: isSelected
                                  ? AppColors.primary2
                                  : WorkspacePalette.muted(
                                      context, AppColors.black2),
                            ),
                            if (item.badgeCount > 0)
                              Positioned(
                                right: -8,
                                top: -8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.error,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    item.badgeCount > 99
                                        ? '99+'
                                        : item.badgeCount.toString(),
                                    style: const TextStyle(
                                      color: AppColors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      selectedIcon:
                          Icon(item.icon, size: 22, color: AppColors.primary2),
                      label: item.label,
                      tooltip: item.label,
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Individual item displayed inside the shared bottom navigation bar.
class BottomBarItem {
  /// Icon shown for this destination.
  final IconData icon;

  /// Visible label under the icon.
  final String label;

  /// Optional badge count, used for cart or notifications.
  final int badgeCount;

  BottomBarItem({
    required this.icon,
    required this.label,
    this.badgeCount = 0,
  });
}
