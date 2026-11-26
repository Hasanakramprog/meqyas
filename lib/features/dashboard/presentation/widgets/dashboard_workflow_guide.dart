import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/motion/interactive_surface_card.dart';

/// Collapsible 4-step interactive workflow banner that teaches users the
/// complete Maqyas lifecycle at a glance and lets them jump straight to any step.
class DashboardWorkflowGuide extends StatelessWidget {
  const DashboardWorkflowGuide({
    super.key,
    required this.isExpanded,
    required this.hasProjects,
    required this.onToggle,
    required this.onCreateProject,
    required this.onGoToProjects,
    required this.onGoToSupply,
    required this.onGoToRemnants,
  });

  final bool isExpanded;
  final bool hasProjects;
  final VoidCallback onToggle;
  final VoidCallback onCreateProject;
  final VoidCallback onGoToProjects;
  final VoidCallback onGoToSupply;
  final VoidCallback onGoToRemnants;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: isExpanded
          ? Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: isDark
                      ? [
                          AppColors.amberPrimary.withValues(alpha: 0.12),
                          AppColors.glassBlue.withValues(alpha: 0.08),
                        ]
                      : [
                          AppColors.amberPrimary.withValues(alpha: 0.08),
                          AppColors.glassBlue.withValues(alpha: 0.05),
                        ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.amberLight.withValues(alpha: 0.30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppColors.amberLight.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.route_rounded,
                          size: 18,
                          color: AppColors.amberLight,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'دليل سير العمل في مِقْيَاس',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              '4 خطوات سريعة من تسجيل المشروع حتى التقطيع والتوريد',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isDark
                                    ? AppColors.slate300
                                    : AppColors.slate600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: onToggle,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: isDark
                              ? AppColors.slate300
                              : AppColors.slate700,
                        ),
                        icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 18),
                        label: const Text(
                          'إخفاء',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final steps = [
                        _WorkflowStepData(
                          number: '1',
                          title: 'أنشئ مشروعاً',
                          subtitle: 'سجّل اسم المشروع وبيانات العميل والموقع',
                          icon: Icons.add_business_rounded,
                          color: AppColors.amberLight,
                          actionLabel: 'إنشاء الآن',
                          onTap: onCreateProject,
                        ),
                        _WorkflowStepData(
                          number: '2',
                          title: 'سجّل القياسات',
                          subtitle: 'أضف الشبابيك والأبواب واختر القطاع والزجاج',
                          icon: Icons.straighten_rounded,
                          color: AppColors.glassBlueLight,
                          actionLabel: hasProjects ? 'افتح مشروعاً' : 'من المشاريع',
                          onTap: onGoToProjects,
                        ),
                        _WorkflowStepData(
                          number: '3',
                          title: 'الاحتياجات والقص',
                          subtitle: 'حساب تلقائي للقضبان (660 سم) وخطط القص PDF',
                          icon: Icons.content_cut_rounded,
                          color: AppColors.success,
                          actionLabel: 'داخل كل مشروع',
                          onTap: onGoToProjects,
                        ),
                        _WorkflowStepData(
                          number: '4',
                          title: 'التوريد والفضلات',
                          subtitle: 'أرسل طلبات للموردين وأعد استخدام بواقي الألمنيوم',
                          icon: Icons.local_shipping_outlined,
                          color: AppColors.screenMesh,
                          actionLabel: 'التوريد / الفضلات',
                          onTap: hasProjects ? onGoToSupply : onGoToRemnants,
                        ),
                      ];

                      if (constraints.maxWidth >= 860) {
                        return Row(
                          children: [
                            for (var i = 0; i < steps.length; i++) ...[
                              Expanded(child: _WorkflowStepTile(step: steps[i])),
                              if (i < steps.length - 1) const SizedBox(width: 10),
                            ],
                          ],
                        );
                      }

                      if (constraints.maxWidth >= 520) {
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: steps
                              .map(
                                (s) => SizedBox(
                                  width: (constraints.maxWidth - 10) / 2,
                                  child: _WorkflowStepTile(step: s),
                                ),
                              )
                              .toList(),
                        );
                      }

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < steps.length; i++) ...[
                              SizedBox(
                                width: 220,
                                child: _WorkflowStepTile(step: steps[i]),
                              ),
                              if (i < steps.length - 1) const SizedBox(width: 10),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _WorkflowStepData {
  const _WorkflowStepData({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.actionLabel,
    required this.onTap,
  });

  final String number;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String actionLabel;
  final VoidCallback onTap;
}

class _WorkflowStepTile extends StatelessWidget {
  const _WorkflowStepTile({required this.step});

  final _WorkflowStepData step;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InteractiveSurfaceCard(
      onTap: step.onTap,
      accentColor: step.color,
      borderRadius: BorderRadius.circular(11),
      padding: const EdgeInsets.all(11),
      backgroundColor: isDark
          ? AppColors.darkSurface.withValues(alpha: 0.85)
          : AppColors.lightSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: step.color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: step.color.withValues(alpha: 0.4)),
                ),
                child: Text(
                  step.number,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                    color: step.color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  step.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
              Icon(step.icon, size: 16, color: step.color),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            step.subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: isDark ? AppColors.slate400 : AppColors.slate600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                step.actionLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: step.color,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_forward_rounded,
                size: 13,
                color: step.color,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
