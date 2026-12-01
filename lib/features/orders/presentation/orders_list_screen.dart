import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import '../../../app/theme/app_colors.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../rules/data/rules_repository.dart';
import '../data/orders_repository.dart';
import '../domain/order_model.dart';

class OrdersListScreen extends ConsumerStatefulWidget {
  final String? initialWorkshopId;

  const OrdersListScreen({super.key, this.initialWorkshopId});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> {
  String _selectedType = 'all';

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider).value;
    final ownerUid = currentUser?.uid ?? '';
    final workshops = ref.watch(ownerWorkshopsProvider(ownerUid)).value ?? [];
    final workshopId = widget.initialWorkshopId?.isNotEmpty == true
        ? widget.initialWorkshopId!
        : (ref.watch(activeWorkshopIdProvider) ??
            (workshops.isNotEmpty
                ? workshops.first.id
                : (currentUser?.workshopId ?? '')));

    final ordersAsync = ref.watch(workshopOrdersProvider(workshopId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('طلبيات التوريد المرسلة للموردين'),
        actions: [
          IconButton(
            tooltip: 'دليل الموردين',
            icon: const Icon(
              Icons.storefront_outlined,
              color: AppColors.amberPrimary,
            ),
            onPressed: () => context.push('/dashboard/owner/suppliers'),
          ),
        ],
      ),
      body: ordersAsync.when(
        data: (orders) {
          final filtered = orders.where((o) {
            if (_selectedType == 'all') return true;
            return o.orderType.name == _selectedType;
          }).toList();

          final alCount =
              orders.where((o) => o.orderType == OrderType.aluminum).length;
          final glCount =
              orders.where((o) => o.orderType == OrderType.glass).length;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _typeChip('الكل (${orders.length})', 'all'),
                    const SizedBox(width: 8),
                    _typeChip(
                      'طلبيات الألمنيوم ($alCount)',
                      OrderType.aluminum.name,
                    ),
                    const SizedBox(width: 8),
                    _typeChip(
                      'طلبيات الزجاج ($glCount)',
                      OrderType.glass.name,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('لا توجد طلبيات مرسلة في هذا التصنيف حالياً'),
                  ),
                )
              else
                ...filtered.map(
                  (order) => _buildOrderCard(context, order, workshopId, theme),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ في تحميل الطلبيات: $e')),
      ),
    );
  }

  Widget _typeChip(String label, String typeKey) {
    final isSelected = _selectedType == typeKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.amberPrimary.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? AppColors.amberPrimary : null,
      ),
      onSelected: (selected) {
        if (selected) setState(() => _selectedType = typeKey);
      },
    );
  }

  Widget _buildOrderCard(
    BuildContext context,
    OrderModel order,
    String workshopId,
    ThemeData theme,
  ) {
    final isGlass = order.orderType == OrderType.glass;
    final dateStr = order.createdAt != null
        ? intl.DateFormat('yyyy-MM-dd HH:mm').format(order.createdAt!)
        : '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(
          '/dashboard/owner/orders/${order.id}?workshopId=$workshopId',
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor:
                    isGlass ? AppColors.glassBlue : AppColors.amberPrimary,
                child: Icon(
                  isGlass ? Icons.window_rounded : Icons.view_in_ar_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.orderNumber} — ${order.supplierName.isNotEmpty ? order.supplierName : order.supplierId}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (order.projectName.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'المشروع: ${order.projectName}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.amberPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'عدد البنود: ${order.items.length}${dateStr.isNotEmpty ? " • $dateStr" : ""}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.slate400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Chip(
                label: Text(
                  order.orderType.arabicLabel,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
