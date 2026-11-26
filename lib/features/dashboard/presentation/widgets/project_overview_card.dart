import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/motion/interactive_surface_card.dart';
import '../../../../core/widgets/motion/staggered_entrance.dart';
import '../../../projects/domain/models/project.dart';

/// Clean, minimalist project card with clear hierarchy, subtle hover/press
/// animation, and lightweight quick actions.
class ProjectOverviewCard extends StatelessWidget {
  const ProjectOverviewCard({
    super.key,
    required this.project,
    required this.index,
    required this.onOpenMeasurements,
    required this.onOpenRequirements,
    required this.onDelete,
  });

  final Project project;
  final int index;
  final VoidCallback onOpenMeasurements;
  final VoidCallback onOpenRequirements;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasUnits = project.unitCount > 0;
    final accent = hasUnits ? AppColors.amberLight : AppColors.glassBlueLight;

    final subtitleParts = <String>[
      if (project.clientName.isNotEmpty) project.clientName,
      if (project.location.isNotEmpty) project.location,
      if (project.clientName.isEmpty && project.clientPhone.isNotEmpty)
        project.clientPhone,
    ];
    final subtitleText = subtitleParts.isNotEmpty
        ? subtitleParts.join(' • ')
        : (hasUnits
              ? 'جاهز لحساب الاحتياجات والقص'
              : 'اضغط لإضافة أول شباك أو باب');

    return StaggeredEntrance(
      index: index,
      child: InteractiveSurfaceCard(
        onTap: onOpenMeasurements,
        accentColor: accent,
        borderRadius: BorderRadius.circular(16),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Soft Icon + Title/Subtitle + Minimal Overflow Menu
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.14 : 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    hasUnits
                        ? Icons.architecture_rounded
                        : Icons.add_home_work_outlined,
                    color: accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          height: 1.25,
                          color: isDark
                              ? AppColors.slate100
                              : AppColors.slate900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate500,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 32,
                  height: 32,
                  child: PopupMenuButton<String>(
                    tooltip: 'خيارات المشروع',
                    padding: EdgeInsets.zero,
                    iconSize: 18,
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      color: isDark ? AppColors.slate400 : AppColors.slate500,
                    ),
                    onSelected: (value) {
                      if (value == 'delete') {
                        onDelete();
                      } else if (value == 'measurements') {
                        onOpenMeasurements();
                      } else if (value == 'requirements') {
                        onOpenRequirements();
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'measurements',
                        child: Row(
                          children: [
                            Icon(
                              Icons.straighten_rounded,
                              size: 18,
                              color: AppColors.amberLight,
                            ),
                            SizedBox(width: 8),
                            Text('فتح القياسات'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'requirements',
                        child: Row(
                          children: [
                            Icon(
                              Icons.assignment_outlined,
                              size: 18,
                              color: AppColors.glassBlueLight,
                            ),
                            SizedBox(width: 8),
                            Text('الاحتياجات والتوريد'),
                          ],
                        ),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'حذف المشروع',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const Spacer(),

            // Hairline Divider
            Divider(
              height: 16,
              thickness: 1,
              color: (isDark ? AppColors.darkBorder : AppColors.lightBorder)
                  .withValues(alpha: 0.65),
            ),

            // Bottom Row: Clean Unit Pill + Lightweight Action Pills
            Row(
              children: [
                // Unit count / status pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark
                            ? AppColors.darkSurface
                            : AppColors.lightCard)
                        .withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.window_rounded,
                        size: 13.5,
                        color: hasUnits
                            ? AppColors.glassBlueLight
                            : AppColors.slate400,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        hasUnits ? '${project.unitCount} وحدة' : 'بدون قياسات',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          fontFamily: hasUnits ? 'monospace' : null,
                          color: isDark
                              ? AppColors.slate200
                              : AppColors.slate700,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Secondary soft pill: Requirements & Supply
                _CardActionPill(
                  icon: Icons.assignment_outlined,
                  label: 'التوريد',
                  color: AppColors.glassBlueLight,
                  filled: false,
                  onTap: onOpenRequirements,
                ),
                const SizedBox(width: 6),

                // Primary soft-accent pill: Measurements
                _CardActionPill(
                  icon: Icons.straighten_rounded,
                  label: hasUnits ? 'القياسات' : 'ابدأ',
                  color: AppColors.amberLight,
                  filled: true,
                  onTap: onOpenMeasurements,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CardActionPill extends StatelessWidget {
  const _CardActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: filled
          ? color.withValues(alpha: isDark ? 0.18 : 0.15)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: color.withValues(alpha: filled ? 0.45 : 0.28),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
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
