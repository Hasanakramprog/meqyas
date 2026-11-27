import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/motion/animated_counter_text.dart';
import '../../../../core/widgets/motion/pulse_status_dot.dart';
import '../../../../core/widgets/theme_toggle_button.dart';
import '../../../rules/data/rules_repository.dart';

/// Unified, responsive top header bar with active workshop switcher,
/// animated interactive KPI pills, and direct hardware/settings shortcuts.
class DashboardHeader extends StatelessWidget implements PreferredSizeWidget {
  const DashboardHeader({
    super.key,
    required this.activeWorkshop,
    required this.activeWorkshopId,
    required this.workshops,
    required this.projectsCount,
    required this.totalUnits,
    required this.activeClients,
    required this.ownerName,
    required this.onWorkshopChanged,
    required this.onAddWorkshop,
    required this.onOpenScanner,
    required this.onOpenRules,
    required this.onSignOut,
    required this.onKpiProjectsTap,
  });

  final WorkshopInfo activeWorkshop;
  final String activeWorkshopId;
  final List<WorkshopInfo> workshops;
  final int projectsCount;
  final int totalUnits;
  final int activeClients;
  final String ownerName;
  final ValueChanged<String> onWorkshopChanged;
  final VoidCallback onAddWorkshop;
  final VoidCallback onOpenScanner;
  final VoidCallback onOpenRules;
  final VoidCallback onSignOut;
  final VoidCallback onKpiProjectsTap;

  @override
  Size get preferredSize => const Size.fromHeight(66);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final showInlineKpis = screenWidth >= 880;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            children: [
              // Brand Mark
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [
                            AppColors.amberPrimary.withValues(alpha: 0.24),
                            AppColors.amberLight.withValues(alpha: 0.12),
                          ]
                        : [
                            AppColors.goldContainer,
                            AppColors.goldLight.withValues(alpha: 0.25),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? AppColors.amberLight.withValues(alpha: 0.45)
                        : AppColors.goldPrimary.withValues(alpha: 0.5),
                  ),
                ),
                child: Icon(
                  Icons.straighten_rounded,
                  color: isDark ? AppColors.amberLight : AppColors.goldDarkText,
                  size: 20,
                ),
              ),
              const SizedBox(width: 9),

              // Brand Name + Workshop Switcher
              Expanded(
                child: Row(
                  children: [
                    Text(
                      'مِقْيَاس',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16.5,
                        color: isDark
                            ? AppColors.amberLight
                            : AppColors.goldDarkText,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PulseStatusDot(
                              color: AppColors.success,
                              size: 7,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: workshops.length > 1
                                  ? DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        isDense: true,
                                        isExpanded: true,
                                        value: workshops.any(
                                              (w) => w.id == activeWorkshopId,
                                            )
                                            ? activeWorkshopId
                                            : workshops.first.id,
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: AppColors.amberLight,
                                          size: 18,
                                        ),
                                        dropdownColor: isDark
                                            ? AppColors.darkCard
                                            : AppColors.lightSurface,
                                        items: workshops.map((w) {
                                          return DropdownMenuItem(
                                            value: w.id,
                                            child: Text(
                                              w.name,
                                              overflow: TextOverflow.ellipsis,
                                              maxLines: 1,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (newId) {
                                          if (newId != null) {
                                            onWorkshopChanged(newId);
                                          }
                                        },
                                      ),
                                    )
                                  : Text(
                                      activeWorkshop.name.isNotEmpty
                                          ? activeWorkshop.name
                                          : 'لوحة إدارة الورشة',
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: onAddWorkshop,
                              borderRadius: BorderRadius.circular(6),
                              child: const Tooltip(
                                message: 'إضافة ورشة جديدة',
                                child: Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(
                                    Icons.add_circle_outline_rounded,
                                    size: 17,
                                    color: AppColors.amberLight,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Center: Interactive Animated KPI Strip on wide screens
              if (showInlineKpis) ...[
                const SizedBox(width: 12),
                DashboardKpiPill(
                  icon: Icons.folder_copy_outlined,
                  label: 'المشاريع',
                  value: projectsCount,
                  color: AppColors.amberLight,
                  onTap: onKpiProjectsTap,
                ),
                const SizedBox(width: 8),
                DashboardKpiPill(
                  icon: Icons.window_rounded,
                  label: 'وحدات القياس',
                  value: totalUnits,
                  color: AppColors.glassBlueLight,
                  onTap: onKpiProjectsTap,
                ),
                const SizedBox(width: 8),
                DashboardKpiPill(
                  icon: Icons.people_alt_outlined,
                  label: 'العملاء',
                  value: activeClients,
                  color: AppColors.success,
                  onTap: onKpiProjectsTap,
                ),
                const SizedBox(width: 12),
              ] else
                const SizedBox(width: 6),

              // Direct Hardware & Engineering Shortcuts
              _HeaderActionChip(
                tooltip: 'ماسح قطع الألمنيوم QR',
                icon: Icons.qr_code_scanner_rounded,
                label: screenWidth >= 640 ? 'ماسح QR' : null,
                color: AppColors.glassBlueLight,
                onTap: onOpenScanner,
              ),
              const SizedBox(width: 6),
              _HeaderActionChip(
                tooltip: 'قواعد المنشار (660 سم)',
                icon: Icons.tune_rounded,
                label: screenWidth >= 640 ? 'القواعد' : null,
                color: AppColors.amberLight,
                onTap: onOpenRules,
              ),
              if (ownerName.isNotEmpty && screenWidth >= 1080) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.engineering_outlined,
                        size: 15,
                        color: AppColors.slate400,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ownerName,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 6),
              const ThemeToggleButton(compact: true),
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'تسجيل الخروج',
                visualDensity: VisualDensity.compact,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.error.withValues(alpha: 0.12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: AppColors.error.withValues(alpha: 0.35),
                    ),
                  ),
                ),
                icon: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.error,
                  size: 18,
                ),
                onPressed: onSignOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable animated KPI metric pill used in both desktop header and mobile strip.
class DashboardKpiPill extends StatelessWidget {
  const DashboardKpiPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.darkCard : AppColors.lightCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(color: color.withValues(alpha: 0.32)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Text(
                '$label:',
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark ? AppColors.slate300 : AppColors.slate700,
                ),
              ),
              const SizedBox(width: 6),
              AnimatedCounterText(
                value: value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderActionChip extends StatelessWidget {
  const _HeaderActionChip({
    required this.tooltip,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final String? label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(color: color.withValues(alpha: 0.38)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: label != null ? 10 : 8,
              vertical: 7,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: color),
                if (label != null) ...[
                  const SizedBox(width: 5),
                  Text(
                    label!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
