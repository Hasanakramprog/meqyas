import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/motion/interactive_surface_card.dart';
import '../../../../core/widgets/motion/pulse_status_dot.dart';
import '../../../../core/widgets/motion/staggered_entrance.dart';
import '../../../orders/domain/order_model.dart';

/// TAB 1: Supply, Purchase Orders & Certified Suppliers Hub.
class SupplyHubTab extends StatelessWidget {
  const SupplyHubTab({
    super.key,
    required this.orders,
    required this.onOpenOrders,
    required this.onOpenSuppliers,
    required this.onOpenOrderDetail,
    required this.onGoToProjects,
  });

  final List<OrderModel> orders;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenSuppliers;
  final ValueChanged<OrderModel> onOpenOrderDetail;
  final VoidCallback onGoToProjects;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quotedCount = orders.where((o) => o.status == OrderStatus.quoted).length;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top 2 Side-by-Side Interactive Hub Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 680;
              final cards = [
                StaggeredEntrance(
                  index: 0,
                  child: DashboardHubActionCard(
                    title: 'طلبات التوريد وأوامر الشراء',
                    subtitle:
                        'متابعة الطلبات المرسلة من احتياجات المشاريع، مراجعة تسعيرات الموردين واعتمادها',
                    badgeText: quotedCount > 0
                        ? '$quotedCount تسعيرة جديدة'
                        : '${orders.length} طلب',
                    icon: Icons.local_shipping_outlined,
                    color: AppColors.glassBlueLight,
                    highlightBadge: quotedCount > 0,
                    onTap: onOpenOrders,
                  ),
                ),
                StaggeredEntrance(
                  index: 1,
                  child: DashboardHubActionCard(
                    title: 'دليل الموردين المعتمدين',
                    subtitle:
                        'استعراض الموردين وأرقام التواصل المباشر عبر واتساب والعناوين والمنتجات',
                    badgeText: 'دليل الموردين',
                    icon: Icons.storefront_rounded,
                    color: AppColors.amberLight,
                    onTap: onOpenSuppliers,
                  ),
                ),
              ];

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 12),
                    Expanded(child: cards[1]),
                  ],
                );
              }
              return Column(
                children: [
                  cards[0],
                  const SizedBox(height: 10),
                  cards[1],
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Recent Orders Section Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'أحدث طلبات التوريد وعروض الأسعار من الموردين',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text('عرض كل الطلبات'),
                onPressed: onOpenOrders,
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Live Recent Orders List or Guided Empty State
          Expanded(
            child: orders.isEmpty
                ? Center(
                    child: StaggeredEntrance(
                      index: 2,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 460),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.glassBlue.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.receipt_long_rounded,
                                size: 34,
                                color: AppColors.glassBlueLight,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'لا توجد طلبات توريد مرسلة بعد',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'افتح أي مشروع ← اضغط «الاحتياجات والتوريد» لإرسال قائمة المواد مباشرة للموردين واستقبال عروض الأسعار هنا.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark
                                    ? AppColors.slate400
                                    : AppColors.slate600,
                              ),
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              icon: const Icon(
                                Icons.architecture_rounded,
                                size: 17,
                              ),
                              label: const Text('العودة إلى المشاريع'),
                              onPressed: onGoToProjects,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: orders.take(6).length,
                    separatorBuilder: (_, _) => const SizedBox(height: 9),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final isQuoted = order.status == OrderStatus.quoted;
                      return StaggeredEntrance(
                        index: index,
                        child: InteractiveSurfaceCard(
                          onTap: () => onOpenOrderDetail(order),
                          accentColor: isQuoted
                              ? AppColors.amberLight
                              : AppColors.glassBlueLight,
                          highlighted: isQuoted,
                          borderRadius: BorderRadius.circular(11),
                          child: ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: (isQuoted
                                        ? AppColors.amberLight
                                        : AppColors.glassBlueLight)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                isQuoted
                                    ? Icons.request_quote_rounded
                                    : Icons.receipt_long_rounded,
                                size: 20,
                                color: isQuoted
                                    ? AppColors.amberLight
                                    : AppColors.glassBlueLight,
                              ),
                            ),
                            title: Text(
                              '${order.orderNumber} • ${order.supplierName}${order.projectName.isNotEmpty ? " (${order.projectName})" : ""}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: Text(
                              'الأصناف المتوفرة: ${order.availableItemsCount}/${order.items.length} • الإجمالي: ${order.computedTotal.toStringAsFixed(2)} ${order.currency}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: isDark
                                    ? AppColors.slate400
                                    : AppColors.slate600,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: (isQuoted
                                        ? AppColors.amberLight
                                        : AppColors.glassBlueLight)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isQuoted) ...[
                                    const PulseStatusDot(
                                      color: AppColors.amberLight,
                                      size: 6,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Text(
                                    order.status.arabicLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: isQuoted
                                          ? AppColors.amberLight
                                          : AppColors.glassBlueLight,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Shared tactile hub action card used in Supply Hub and Workshop Tools tabs.
class DashboardHubActionCard extends StatelessWidget {
  const DashboardHubActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.icon,
    required this.color,
    required this.onTap,
    this.helperHint,
    this.highlightBadge = false,
  });

  final String title;
  final String subtitle;
  final String badgeText;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? helperHint;
  final bool highlightBadge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InteractiveSurfaceCard(
      onTap: onTap,
      accentColor: color,
      borderRadius: BorderRadius.circular(12),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: highlightBadge
                            ? AppColors.amberLight
                            : color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: highlightBadge
                              ? AppColors.darkBackground
                              : color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                ),
                if (helperHint != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 13,
                        color: color,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          helperHint!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: isDark ? AppColors.slate500 : AppColors.slate400,
          ),
        ],
      ),
    );
  }
}
