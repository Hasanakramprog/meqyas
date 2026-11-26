import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/motion/staggered_entrance.dart';
import 'supply_hub_tab.dart';

/// TAB 2: Workshop Engineering Tools, Rules & Branches Hub.
class WorkshopToolsTab extends StatelessWidget {
  const WorkshopToolsTab({
    super.key,
    required this.availableRemnantsCount,
    required this.workshopsCount,
    required this.onOpenRules,
    required this.onOpenRemnants,
    required this.onOpenScanner,
    required this.onAddWorkshop,
  });

  final int availableRemnantsCount;
  final int workshopsCount;
  final VoidCallback onOpenRules;
  final VoidCallback onOpenRemnants;
  final VoidCallback onOpenScanner;
  final VoidCallback onAddWorkshop;

  @override
  Widget build(BuildContext context) {
    final tools = [
      (
        title: 'قواعد التقطيع ومعايير منشار 660 سم',
        desc: 'تخصيص معادلات الخصم وسماكة شفرة المنشار وطول القضيب القياسي',
        hint: 'تُضبط مرة واحدة لتطبّق على كل المشاريع',
        badge: 'إعدادات القص',
        icon: Icons.tune_rounded,
        color: AppColors.amberLight,
        onTap: onOpenRules,
      ),
      (
        title: 'مخزون الفضلات (Remnants)',
        desc: 'إدارة بواقي قضبان الألمنيوم الصالحة لإعادة الاستخدام وتقليل الهدر',
        hint: 'متوفر حالياً: $availableRemnantsCount قطعة قابلة للاستخدام',
        badge: '$availableRemnantsCount قطعة',
        icon: Icons.inventory_2_outlined,
        color: AppColors.success,
        onTap: onOpenRemnants,
      ),
      (
        title: 'ماسح قطع الألمنيوم QR',
        desc: 'مسح ملصقات القطع المقصوصة في الورشة للتحقق من الأبعاد والوحدة',
        hint: 'مفيد لفرز القطع بسرعة أثناء التجميع',
        badge: 'ماسح فوري',
        icon: Icons.qr_code_scanner_rounded,
        color: AppColors.glassBlueLight,
        onTap: onOpenScanner,
      ),
      (
        title: 'إضافة فرع / ورشة عمل جديدة',
        desc: 'تسجيل ورشة إضافية تحت حسابك والتبديل الفوري بينها من الشريط العلوي',
        hint: 'الفروع المسجلة حالياً: $workshopsCount',
        badge: 'إدارة الفروع',
        icon: Icons.add_home_work_rounded,
        color: AppColors.amberPrimary,
        onTap: onAddWorkshop,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 680 ? 2 : 1;
          return GridView.builder(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: tools.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 126,
            ),
            itemBuilder: (context, index) {
              final t = tools[index];
              return StaggeredEntrance(
                index: index,
                child: DashboardHubActionCard(
                  title: t.title,
                  subtitle: t.desc,
                  helperHint: t.hint,
                  badgeText: t.badge,
                  icon: t.icon,
                  color: t.color,
                  onTap: t.onTap,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
