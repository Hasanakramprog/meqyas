import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' as intl;

import '../../../app/theme/app_colors.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../orders/data/orders_repository.dart';
import '../../orders/domain/order_model.dart';

class SupplierOrdersScreen extends ConsumerStatefulWidget {
  const SupplierOrdersScreen({super.key});

  @override
  ConsumerState<SupplierOrdersScreen> createState() =>
      _SupplierOrdersScreenState();
}

class _SupplierOrdersScreenState extends ConsumerState<SupplierOrdersScreen> {
  String _selectedType = 'all';

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider).value;
    final supplierId = currentUser?.supplierId ?? '';
    final ordersAsync = ref.watch(supplierOrdersProvider(supplierId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('الطلبيات الواردة من الورش'),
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
              // Read-only notice
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.glassBlue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.glassBlue.withValues(alpha: 0.25),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.visibility_outlined,
                      size: 18,
                      color: AppColors.glassBlueLight,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الطلبيات للعرض وتحميل PDF والتواصل عبر واتساب — الأسعار والاتفاق تتم خارج التطبيق.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('الكل (${orders.length})', 'all'),
                    const SizedBox(width: 8),
                    _chip('طلبيات الألمنيوم ($alCount)', OrderType.aluminum.name),
                    const SizedBox(width: 8),
                    _chip('طلبيات الزجاج ($glCount)', OrderType.glass.name),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('لا توجد طلبيات واردة حالياً'),
                  ),
                )
              else
                ...filtered.map((order) {
                  final isGlass = order.orderType == OrderType.glass;
                  final dateStr = order.createdAt != null
                      ? intl.DateFormat('yyyy-MM-dd HH:mm')
                          .format(order.createdAt!)
                      : '';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => context.push(
                        '/dashboard/supplier/orders/${order.id}',
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: isGlass
                                  ? AppColors.glassBlue
                                  : AppColors.amberPrimary,
                              child: Icon(
                                isGlass
                                    ? Icons.window_rounded
                                    : Icons.view_in_ar_rounded,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${order.orderNumber} — ${order.workshopName.isNotEmpty ? order.workshopName : "ورشة ألمنيوم"}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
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
                }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ في تحميل الطلبيات: $e')),
      ),
    );
  }

  Widget _chip(String label, String key) {
    final isSelected = _selectedType == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.amberPrimary.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? AppColors.amberPrimary : null,
      ),
      onSelected: (selected) {
        if (selected) setState(() => _selectedType = key);
      },
    );
  }
}
