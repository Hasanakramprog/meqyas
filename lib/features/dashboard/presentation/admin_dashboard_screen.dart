import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/offline_sync_banner.dart';
import '../../../core/widgets/theme_toggle_button.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('لوحة الإدارة العامة (Admin)'),
        actions: [
          const ThemeToggleButton(compact: true),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => OfflineLogoutGuard.confirmAndSignOut(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.success, size: 28),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'إدارة قواعد الحسابات والمستخدمين والكتالوج',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'إصدارات القواعد المعتمدة • سجلات التدقيق Audit Logs • إعداد الموردين',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark ? AppColors.slate400 : AppColors.slate600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('أقسام الإدارة', style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                _buildAdminGrid(context, isDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAdminGrid(BuildContext context, bool isDark) {
    final items = [
      {
        'title': 'إدارة وتفعيل المستخدمين',
        'desc': 'تفعيل حسابات الورش والموردين الجدد بضغطة واحدة وإدارة الصلاحيات',
        'icon': Icons.verified_user_outlined,
        'color': AppColors.success,
        'route': '/dashboard/admin/users',
      },
      {
        'title': 'إدارة أنواع العناصر (Item Types)',
        'desc': 'إضافة وتعديل أنواع العناصر (شباك، واجهة، أبواب...) وربطها بقواعد القص والإكسسوارات',
        'icon': Icons.widgets_outlined,
        'color': AppColors.amberLight,
        'route': '/dashboard/admin/item-types',
      },
      {
        'title': 'قواعد الحسابات الهندسية',
        'desc': 'تحرير واعتماد معادلات القطاعات والزجاج',
        'icon': Icons.rule_folder_outlined,
        'color': AppColors.amberPrimary,
        'route': '/dashboard/admin/rules',
      },
      {
        'title': 'إدارة الموردين والحسابات',
        'desc': 'إنشاء حسابات الموردين وإدارة بيانات الاتصال',
        'icon': Icons.local_shipping_outlined,
        'color': AppColors.glassBlue,
        'route': '/dashboard/admin/suppliers',
      },
      {
        'title': 'الكتالوج العام للأصناف',
        'desc': 'استيراد وتصدير إكسل وإدارة التصنيفات',
        'icon': Icons.category_outlined,
        'color': AppColors.success,
        'route': '/dashboard/admin/catalog',
      },
      {
        'title': 'مراقبة أوامر الشراء والطلبات',
        'desc': 'متابعة طلبات التوريد وتأكيد المخزون',
        'icon': Icons.receipt_long_rounded,
        'color': AppColors.amberPrimary,
        'route': '/dashboard/admin/orders',
      },
      {
        'title': 'بوابة الموردين والأسعار والمخزون',
        'desc': 'إدارة تسعير الموردين والأرصدة وحركات المستودع',
        'icon': Icons.inventory_2_outlined,
        'color': AppColors.glassBlueLight,
        'route': '/dashboard/supplier',
      },
      {
        'title': 'سجلات التدقيق (Audit Logs)',
        'desc': 'مراقبة التعديلات والعمليات الحساسة',
        'icon': Icons.history_edu_rounded,
        'color': AppColors.slate500,
        'route': '/dashboard/admin/rules',
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 440,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 2.5,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final color = item['color'] as Color;
        final route = item['route'] as String;
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.push(route),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(item['icon'] as IconData, color: color, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item['title'] as String,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item['desc'] as String,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: isDark ? AppColors.slate400 : AppColors.slate600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
