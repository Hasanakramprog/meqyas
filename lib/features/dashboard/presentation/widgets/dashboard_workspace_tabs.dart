import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/motion/pulse_status_dot.dart';

/// Top workspace bar for tablet/desktop (segmented tabs + primary CTA + guide toggle),
/// plus a clean mobile action header when NavigationBar is shown at the bottom.
class DashboardWorkspaceBar extends StatelessWidget {
  const DashboardWorkspaceBar({
    super.key,
    required this.selectedIndex,
    required this.isMobileLayout,
    required this.projectsCount,
    required this.ordersCount,
    required this.quotedOrdersCount,
    required this.availableRemnantsCount,
    required this.isGuideExpanded,
    required this.onTabSelected,
    required this.onCreateProject,
    required this.onToggleGuide,
  });

  final int selectedIndex;
  final bool isMobileLayout;
  final int projectsCount;
  final int ordersCount;
  final int quotedOrdersCount;
  final int availableRemnantsCount;
  final bool isGuideExpanded;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCreateProject;
  final VoidCallback onToggleGuide;

  static const _tabTitles = [
    'المشاريع والقياسات',
    'التوريد والموردين',
    'أدوات وإعدادات الورشة',
    'مخزن الفضلات',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: isMobileLayout
              ? Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _tabTitles[selectedIndex.clamp(0, 3)],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          if (quotedOrdersCount > 0 && selectedIndex != 1)
                            GestureDetector(
                              onTap: () => onTabSelected(1),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const PulseStatusDot(
                                    color: AppColors.amberLight,
                                    size: 6,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$quotedOrdersCount تسعيرة جديدة بانتظار المراجعة',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.amberLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (selectedIndex == 0) ...[
                      _GuideToggleButton(
                        isExpanded: isGuideExpanded,
                        compact: true,
                        onTap: onToggleGuide,
                      ),
                      const SizedBox(width: 8),
                      _PrimaryNewProjectButton(
                        compact: true,
                        onPressed: onCreateProject,
                      ),
                    ],
                  ],
                )
              : Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    // Segmented Workspace Tabs
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _WorkspaceTabPill(
                            isSelected: selectedIndex == 0,
                            icon: Icons.architecture_rounded,
                            label: 'المشاريع والقياسات',
                            count: projectsCount,
                            onTap: () => onTabSelected(0),
                          ),
                          const SizedBox(width: 8),
                          _WorkspaceTabPill(
                            isSelected: selectedIndex == 1,
                            icon: Icons.local_shipping_outlined,
                            label: 'التوريد والموردين',
                            count: ordersCount,
                            urgentBadgeText: quotedOrdersCount > 0
                                ? '$quotedOrdersCount تسعيرة جديدة'
                                : null,
                            onTap: () => onTabSelected(1),
                          ),
                          const SizedBox(width: 8),
                          _WorkspaceTabPill(
                            isSelected: selectedIndex == 2,
                            icon: Icons.handyman_outlined,
                            label: 'أدوات الورشة',
                            onTap: () => onTabSelected(2),
                          ),
                          const SizedBox(width: 8),
                          _WorkspaceTabPill(
                            isSelected: selectedIndex == 3,
                            icon: Icons.layers_rounded,
                            label: 'مخزن الفضلات',
                            count: availableRemnantsCount,
                            onTap: () => onTabSelected(3),
                          ),
                        ],
                      ),
                    ),

                    // Clean, Deduplicated Primary Actions (Projects tab only)
                    if (selectedIndex == 0)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _GuideToggleButton(
                            isExpanded: isGuideExpanded,
                            compact: false,
                            onTap: onToggleGuide,
                          ),
                          const SizedBox(width: 8),
                          _PrimaryNewProjectButton(
                            compact: false,
                            onPressed: onCreateProject,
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

/// Mobile-only bottom navigation bar for comfortable thumb reach (< 700px).
class DashboardMobileBottomNav extends StatelessWidget {
  const DashboardMobileBottomNav({
    super.key,
    required this.selectedIndex,
    required this.quotedOrdersCount,
    required this.availableRemnantsCount,
    required this.onTabSelected,
  });

  final int selectedIndex;
  final int quotedOrdersCount;
  final int availableRemnantsCount;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onTabSelected,
        height: 64,
        backgroundColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.amberPrimary.withValues(alpha: 0.20),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.architecture_outlined),
            selectedIcon: Icon(
              Icons.architecture_rounded,
              color: AppColors.amberLight,
            ),
            label: 'المشاريع',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: quotedOrdersCount > 0,
              backgroundColor: AppColors.amberLight,
              textColor: AppColors.darkBackground,
              label: Text('$quotedOrdersCount'),
              child: const Icon(Icons.local_shipping_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: quotedOrdersCount > 0,
              backgroundColor: AppColors.amberLight,
              textColor: AppColors.darkBackground,
              label: Text('$quotedOrdersCount'),
              child: const Icon(
                Icons.local_shipping_rounded,
                color: AppColors.amberLight,
              ),
            ),
            label: 'التوريد',
          ),
          const NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(
              Icons.handyman_rounded,
              color: AppColors.amberLight,
            ),
            label: 'الأدوات',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: availableRemnantsCount > 0,
              backgroundColor: AppColors.success,
              textColor: Colors.white,
              label: Text('$availableRemnantsCount'),
              child: const Icon(Icons.layers_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: availableRemnantsCount > 0,
              backgroundColor: AppColors.success,
              textColor: Colors.white,
              label: Text('$availableRemnantsCount'),
              child: const Icon(
                Icons.layers_rounded,
                color: AppColors.amberLight,
              ),
            ),
            label: 'الفضلات',
          ),
        ],
      ),
    );
  }
}

class _WorkspaceTabPill extends StatelessWidget {
  const _WorkspaceTabPill({
    required this.isSelected,
    required this.icon,
    required this.label,
    this.count,
    this.urgentBadgeText,
    required this.onTap,
  });

  final bool isSelected;
  final IconData icon;
  final String label;
  final int? count;
  final String? urgentBadgeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 190),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.amberPrimary.withValues(alpha: 0.18)
              : (isDark ? AppColors.darkCard : AppColors.lightCard),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? AppColors.amberLight
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isSelected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 17,
              color: isSelected
                  ? AppColors.amberLight
                  : (isDark ? AppColors.slate300 : AppColors.slate600),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected
                    ? AppColors.amberLight
                    : (isDark ? AppColors.slate200 : AppColors.slate800),
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.amberLight.withValues(alpha: 0.22)
                      : (isDark
                            ? AppColors.darkBorder.withValues(alpha: 0.7)
                            : AppColors.lightBorder.withValues(alpha: 0.65)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'monospace',
                    color: isSelected
                        ? AppColors.amberLight
                        : (isDark ? AppColors.slate300 : AppColors.slate700),
                  ),
                ),
              ),
            ],
            if (urgentBadgeText != null) ...[
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.amberLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const PulseStatusDot(
                      color: AppColors.darkBackground,
                      size: 5,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      urgentBadgeText!,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: AppColors.darkBackground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuideToggleButton extends StatelessWidget {
  const _GuideToggleButton({
    required this.isExpanded,
    required this.compact,
    required this.onTap,
  });

  final bool isExpanded;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: isExpanded ? 'إخفاء دليل سير العمل' : 'عرض دليل سير العمل',
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 9 : 11,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: isExpanded
                ? AppColors.glassBlue.withValues(alpha: 0.16)
                : (isDark ? AppColors.darkCard : AppColors.lightCard),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isExpanded
                  ? AppColors.glassBlueLight
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isExpanded
                    ? Icons.help_rounded
                    : Icons.help_outline_rounded,
                size: 16,
                color: isExpanded
                    ? AppColors.glassBlueLight
                    : (isDark ? AppColors.slate300 : AppColors.slate700),
              ),
              if (!compact) ...[
                const SizedBox(width: 6),
                Text(
                  'دليل الاستخدام',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isExpanded
                        ? AppColors.glassBlueLight
                        : (isDark ? AppColors.slate200 : AppColors.slate800),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryNewProjectButton extends StatelessWidget {
  const _PrimaryNewProjectButton({
    required this.compact,
    required this.onPressed,
  });

  final bool compact;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.add_rounded, size: 18),
      label: Text(
        compact ? 'جديد' : 'مشروع جديد',
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.amberLight,
        foregroundColor: AppColors.darkBackground,
        elevation: 0,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: 10,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      onPressed: onPressed,
    );
  }
}
