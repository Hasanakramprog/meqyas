import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/domain/catalog_item.dart';
import '../../orders/data/orders_repository.dart';
import '../../orders/data/whatsapp_order_dispatcher.dart';
import '../../orders/domain/order_model.dart';
import '../../projects/presentation/widgets/project_stepper_bar.dart';
import '../../rules/data/rules_repository.dart';
import '../../suppliers/data/suppliers_repository.dart';
import '../../suppliers/domain/supplier.dart';
import '../data/cart_repository.dart';
import '../domain/cart_item.dart';

class CartScreen extends ConsumerStatefulWidget {
  final String? initialWorkshopId;
  final String? projectId;

  const CartScreen({super.key, this.initialWorkshopId, this.projectId});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  // Per-order selection (never fixed in advance — Spec §2)
  String? _selectedAluminumSupplierId;
  String? _selectedGlassSupplierId;
  final TextEditingController _orderNotesCtrl = TextEditingController();
  bool _isSendingOrders = false;

  @override
  void dispose() {
    _orderNotesCtrl.dispose();
    super.dispose();
  }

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

    final activeWorkshop = workshops.firstWhere(
      (w) => w.id == workshopId,
      orElse: () => WorkshopInfo(
        id: workshopId,
        name: 'ورشة العمل',
        location: '',
        phone: currentUser?.phone ?? '',
      ),
    );

    final cartAsync = ref.watch(workshopCartProvider(workshopId));
    final aluminumSuppliers = ref.watch(aluminumSuppliersProvider);
    final glassSuppliers = ref.watch(glassSuppliersProvider);
    final catalogItems = ref.watch(activeCatalogItemsProvider).value ?? [];

    // Ensure selected IDs still exist in active lists
    final validAlSupplierId = (_selectedAluminumSupplierId != null &&
            aluminumSuppliers.any((s) => s.id == _selectedAluminumSupplierId))
        ? _selectedAluminumSupplierId
        : null;
    final validGlSupplierId = (_selectedGlassSupplierId != null &&
            glassSuppliers.any((s) => s.id == _selectedGlassSupplierId))
        ? _selectedGlassSupplierId
        : null;

    final selectedAlSupplier = validAlSupplierId != null
        ? aluminumSuppliers.firstWhere((s) => s.id == validAlSupplierId)
        : null;
    final selectedGlSupplier = validGlSupplierId != null
        ? glassSuppliers.firstWhere((s) => s.id == validGlSupplierId)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('سلة احتياجات المواد والتوريد'),
        bottom: (widget.projectId != null && widget.projectId!.isNotEmpty)
            ? PreferredSize(
                preferredSize: const Size.fromHeight(58),
                child: ProjectStepperBar(
                  projectId: widget.projectId!,
                  workshopId: workshopId,
                  activeStep: 3,
                ),
              )
            : null,
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.receipt_long_rounded, size: 18),
            label: const Text('طلباتي'),
            onPressed: () => context.push(
              '/dashboard/owner/orders?workshopId=$workshopId',
            ),
          ),
          IconButton(
            tooltip: 'إضافة صنف للسلة يدوياً',
            icon: const Icon(
              Icons.add_shopping_cart_rounded,
              color: AppColors.amberPrimary,
            ),
            onPressed: () => _showAddManualItemDialog(
              context,
              workshopId,
              catalogItems,
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          (widget.projectId != null && widget.projectId!.isNotEmpty)
              ? Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.darkSurface
                        : Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.cut_rounded),
                      label: const Text('التالي: الانتقال إلى 4 · القصّ'),
                      onPressed: () {
                        context.push(
                          '/dashboard/owner/cut-plan?projectId=${widget.projectId}&workshopId=$workshopId',
                        );
                      },
                    ),
                  ),
                )
              : null,
      body: cartAsync.when(
        data: (rawItems) {
          final items =
              (widget.projectId != null && widget.projectId!.isNotEmpty)
                  ? rawItems
                      .where((i) => i.sourceProjectId == widget.projectId)
                      .toList()
                  : rawItems;

          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      size: 64,
                      color: AppColors.slate400,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'سلة الاحتياجات فارغة حالياً',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'يمكنك تجميع بروفيلات الألمنيوم والزجاج والإكسسوارات والكاوتشوك تلقائياً من صفحة المشروع أو إضافة أصناف يدوياً.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.slate400),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('إضافة صنف من الكتالوج'),
                          onPressed: () => _showAddManualItemDialog(
                            context,
                            workshopId,
                            catalogItems,
                          ),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.receipt_long_rounded),
                          label: const Text('عرض الطلبات السابقة'),
                          onPressed: () => context.push(
                            '/dashboard/owner/orders?workshopId=$workshopId',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }

          // Automatic Split into Aluminum Order + Glass Order (Spec §2)
          final aluminumItems =
              items.where((i) => !i.isGlassCategory).toList();
          final glassItems = items.where((i) => i.isGlassCategory).toList();

          final canSend = !_isSendingOrders &&
              (aluminumItems.isEmpty || selectedAlSupplier != null) &&
              (glassItems.isEmpty || selectedGlSupplier != null);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              // Split & No-Price Info Banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.glassBlue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: AppColors.glassBlue.withValues(alpha: 0.28),
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.call_split_rounded,
                      color: AppColors.glassBlueLight,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تُقسم الطلبية تلقائياً إلى (طلبية ألمنيوم) و(طلبية زجاج) بدون أسعار — اختر المورد لكل جزء (موردَين مختلفَين أو نفس المورد الشامل).',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Clear Cart Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'إجمالي البنود (${items.length})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(
                      Icons.delete_sweep_outlined,
                      color: AppColors.error,
                      size: 18,
                    ),
                    label: const Text(
                      'إفراغ السلة',
                      style: TextStyle(color: AppColors.error),
                    ),
                    onPressed: () async {
                      await ref.read(cartRepositoryProvider).clearCartItems(
                            workshopId,
                            itemIdsToDelete: (widget.projectId != null &&
                                    widget.projectId!.isNotEmpty)
                                ? items.map((e) => e.id).toList()
                                : null,
                          );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // PART 1: Aluminum Order (Profiles + Accessories + Rubber/Gaskets)
              if (aluminumItems.isNotEmpty) ...[
                _buildSplitOrderSection(
                  context: context,
                  workshopId: workshopId,
                  title: 'طلبية الألمنيوم (البروفيلات والإكسسوارات والكاوتشوك)',
                  icon: Icons.view_in_ar_rounded,
                  accentColor: AppColors.amberPrimary,
                  items: aluminumItems,
                  eligibleSuppliers: aluminumSuppliers,
                  selectedSupplierId: validAlSupplierId,
                  onSupplierChanged: (val) =>
                      setState(() => _selectedAluminumSupplierId = val),
                  shortcutSameComprehensive:
                      glassItems.isNotEmpty &&
                              selectedAlSupplier?.type ==
                                  SupplierType.comprehensive &&
                              validGlSupplierId != validAlSupplierId
                          ? () => setState(
                                () => _selectedGlassSupplierId =
                                    validAlSupplierId,
                              )
                          : null,
                  shortcutLabel: 'إرسال طلبية الزجاج لنفس المورد الشامل أيضاً',
                ),
                const SizedBox(height: 14),
              ],

              // PART 2: Glass Order
              if (glassItems.isNotEmpty) ...[
                _buildSplitOrderSection(
                  context: context,
                  workshopId: workshopId,
                  title: 'طلبية الزجاج (النوع، السماكة، المقاسات، العدد)',
                  icon: Icons.window_rounded,
                  accentColor: AppColors.glassBlue,
                  items: glassItems,
                  eligibleSuppliers: glassSuppliers,
                  selectedSupplierId: validGlSupplierId,
                  onSupplierChanged: (val) =>
                      setState(() => _selectedGlassSupplierId = val),
                  shortcutSameComprehensive:
                      aluminumItems.isNotEmpty &&
                              selectedGlSupplier?.type ==
                                  SupplierType.comprehensive &&
                              validAlSupplierId != validGlSupplierId
                          ? () => setState(
                                () => _selectedAluminumSupplierId =
                                    validGlSupplierId,
                              )
                          : null,
                  shortcutLabel: 'إرسال طلبية الألمنيوم لنفس المورد الشامل أيضاً',
                ),
                const SizedBox(height: 14),
              ],

              // General Notes
              TextField(
                controller: _orderNotesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'ملاحظات عامة على الطلبية (اختياري)',
                  hintText: 'مثال: يرجى تجهيز البارات والزجاج صباح الغد...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Primary Send CTA ("إرسال للمورد")
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: _isSendingOrders
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isSendingOrders
                      ? 'جارٍ إرسال الطلبية وتجهيز ملف PDF...'
                      : 'إرسال للمورد (في التطبيق + PDF على واتساب)',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                  ),
                ),
                onPressed: canSend
                    ? () => _sendSplitOrders(
                          context: context,
                          workshop: activeWorkshop,
                          aluminumItems: aluminumItems,
                          glassItems: glassItems,
                          aluminumSupplier: selectedAlSupplier,
                          glassSupplier: selectedGlSupplier,
                          actorUid: ownerUid,
                        )
                    : null,
              ),
              if (!canSend && !_isSendingOrders)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'يرجى اختيار المورد لكل طلبية قبل الإرسال.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.amberPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ في تحميل السلة: $e')),
      ),
    );
  }

  Widget _buildSplitOrderSection({
    required BuildContext context,
    required String workshopId,
    required String title,
    required IconData icon,
    required Color accentColor,
    required List<CartItem> items,
    required List<Supplier> eligibleSuppliers,
    required String? selectedSupplierId,
    required ValueChanged<String?> onSupplierChanged,
    VoidCallback? shortcutSameComprehensive,
    String shortcutLabel = '',
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: accentColor.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: accentColor, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        '${items.length} بند',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.slate400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Per-order Supplier Picker
            if (eligibleSuppliers.isEmpty)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'لا يوجد مورد معتمد متاح لهذا النوع حالياً. تواصل مع الأدمن لاعتماد مورد.',
                  style: TextStyle(fontSize: 12, color: AppColors.error),
                ),
              )
            else ...[
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: selectedSupplierId,
                hint: const Text('اختر المورد لهذه الطلبية *'),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_shipping_outlined, size: 19),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                ),
                items: eligibleSuppliers
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(
                          '${s.name} (${s.type.arabicLabel})${s.displayRegion.isNotEmpty ? " — ${s.displayRegion}" : ""}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onSupplierChanged,
              ),
              if (shortcutSameComprehensive != null) ...[
                const SizedBox(height: 8),
                ActionChip(
                  avatar: const Icon(
                    Icons.done_all_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  label: Text(
                    shortcutLabel,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  onPressed: shortcutSameComprehensive,
                ),
              ],
            ],
            const Divider(height: 22),

            // Line Items (Quantities & Dimensions ONLY — NO prices)
            ...items.map((item) => _buildCartItemRow(context, workshopId, item, isDark)),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItemRow(
    BuildContext context,
    String workshopId,
    CartItem item,
    bool isDark,
  ) {
    final qtyStr = item.qty == item.qty.roundToDouble()
        ? item.qty.toInt().toString()
        : item.qty.toStringAsFixed(1);

    final specChips = <String>[];
    if (item.isGlassCategory) {
      if (item.glassType.isNotEmpty) specChips.add('النوع: ${item.glassType}');
      if (item.glassThicknessMm > 0) {
        specChips.add('السماكة: ${item.glassThicknessMm.toStringAsFixed(0)} ملم');
      }
      if (item.paneWidthCm > 0 && item.paneHeightCm > 0) {
        specChips.add(
          'المقاس: ${item.paneWidthCm}×${item.paneHeightCm} سم',
        );
      }
      if (item.paneCount > 0) specChips.add('العدد: ${item.paneCount} لوح');
    } else {
      if (item.profileCode.isNotEmpty) {
        specChips.add('البروفيل: ${item.profileCode}');
      }
      if (item.color.isNotEmpty) specChips.add('اللون: ${item.color}');
      if (item.barLengthCm > 0) {
        specChips.add('الطول: ${item.barLengthCm.toStringAsFixed(0)} سم');
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurface.withValues(alpha: 0.6)
            : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nameArabic,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    if (specChips.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        specChips.join(' • '),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.slate400,
                        ),
                      ),
                    ],
                    if (item.note.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'ملاحظة: ${item.note}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.slate400,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'تعديل الكمية أو الملاحظة',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () =>
                    _showEditCartItemDialog(context, workshopId, item),
              ),
              IconButton(
                tooltip: 'حذف من السلة',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                  size: 18,
                ),
                onPressed: () => ref
                    .read(cartRepositoryProvider)
                    .deleteCartItem(workshopId, item.id),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: item.qty > 1
                    ? () => ref.read(cartRepositoryProvider).saveCartItem(
                          workshopId,
                          item.copyWith(qty: item.qty - 1),
                        )
                    : null,
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.amberPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.isGlassCategory && item.paneCount > 0
                      ? '${item.paneCount} لوح ($qtyStr ${CatalogUnit.arabicLabel(item.unit)})'
                      : '$qtyStr ${CatalogUnit.arabicLabel(item.unit)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: () => ref.read(cartRepositoryProvider).saveCartItem(
                      workshopId,
                      item.copyWith(qty: item.qty + 1),
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _sendSplitOrders({
    required BuildContext context,
    required WorkshopInfo workshop,
    required List<CartItem> aluminumItems,
    required List<CartItem> glassItems,
    required Supplier? aluminumSupplier,
    required Supplier? glassSupplier,
    required String actorUid,
  }) async {
    setState(() => _isSendingOrders = true);
    try {
      final ordersRepo = ref.read(ordersRepositoryProvider);
      final batchGroupId = 'batch_${DateTime.now().millisecondsSinceEpoch}';
      final dispatchedEntries = <DispatchedOrderEntry>[];
      final orderedCartIds = <String>[];

      List<OrderLineItem> mapItems(List<CartItem> list) {
        return list
            .map(
              (c) => OrderLineItem(
                itemId: c.itemId,
                nameArabic: c.nameArabic,
                category: c.category,
                qty: c.qty,
                unit: c.unit,
                unitPrice: 0.0, // Strictly price-free (Spec §4)
                projectId: c.sourceProjectId,
                projectName: c.sourceProjectName,
                unitId: c.sourceUnitId,
                note: c.note,
                profileCode: c.profileCode,
                color: c.color,
                barLengthCm: c.barLengthCm,
                glassType: c.glassType,
                glassThicknessMm: c.glassThicknessMm,
                paneWidthCm: c.paneWidthCm,
                paneHeightCm: c.paneHeightCm,
                paneCount: c.paneCount,
              ),
            )
            .toList();
      }

      // 1. Create Aluminum Order (if aluminum/accessories/rubber items exist)
      if (aluminumItems.isNotEmpty && aluminumSupplier != null) {
        final alOrder = await ordersRepo.createOrder(
          workshopId: workshop.id,
          workshopName: workshop.name,
          workshopPhone: workshop.phone,
          workshopLocation: workshop.location,
          supplierId: aluminumSupplier.id,
          supplierName: aluminumSupplier.name,
          items: mapItems(aluminumItems),
          orderType: OrderType.aluminum,
          batchGroupId: batchGroupId,
          projectId: aluminumItems.first.sourceProjectId,
          projectName: aluminumItems.first.sourceProjectName,
          notes: _orderNotesCtrl.text.trim(),
          initialStatus: OrderStatus.sent,
          actorUid: actorUid,
        );
        orderedCartIds.addAll(aluminumItems.map((e) => e.id));

        final entry = await WhatsAppOrderDispatcher.prepareAndUploadPdf(
          order: alOrder,
          supplier: aluminumSupplier,
          ordersRepository: ordersRepo,
        );
        dispatchedEntries.add(entry);
      }

      // 2. Create Glass Order (if glass items exist)
      if (glassItems.isNotEmpty && glassSupplier != null) {
        final glOrder = await ordersRepo.createOrder(
          workshopId: workshop.id,
          workshopName: workshop.name,
          workshopPhone: workshop.phone,
          workshopLocation: workshop.location,
          supplierId: glassSupplier.id,
          supplierName: glassSupplier.name,
          items: mapItems(glassItems),
          orderType: OrderType.glass,
          batchGroupId: batchGroupId,
          projectId: glassItems.first.sourceProjectId,
          projectName: glassItems.first.sourceProjectName,
          notes: _orderNotesCtrl.text.trim(),
          initialStatus: OrderStatus.sent,
          actorUid: actorUid,
        );
        orderedCartIds.addAll(glassItems.map((e) => e.id));

        final entry = await WhatsAppOrderDispatcher.prepareAndUploadPdf(
          order: glOrder,
          supplier: glassSupplier,
          ordersRepository: ordersRepo,
        );
        dispatchedEntries.add(entry);
      }

      // 3. Clear ordered items from cart and reset per-order supplier picks
      if (orderedCartIds.isNotEmpty) {
        await ref.read(cartRepositoryProvider).clearCartItems(
              workshop.id,
              itemIdsToDelete: orderedCartIds,
            );
      }
      if (mounted) {
        setState(() {
          _selectedAluminumSupplierId = null;
          _selectedGlassSupplierId = null;
          _orderNotesCtrl.clear();
        });
      }

      // 4. Show simultaneous WhatsApp PDF dispatch dialog for the selected supplier(s) only
      if (context.mounted && dispatchedEntries.isNotEmpty) {
        await WhatsAppOrderDispatcher.showDispatchDialog(
          context: context,
          entries: dispatchedEntries,
          onViewOrders: () {
            if (context.mounted) {
              context.push('/dashboard/owner/orders?workshopId=${workshop.id}');
            }
          },
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال الطلبية: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingOrders = false);
    }
  }

  Future<void> _showEditCartItemDialog(
    BuildContext context,
    String workshopId,
    CartItem item,
  ) async {
    final qtyCtrl = TextEditingController(text: item.qty.toString());
    final noteCtrl = TextEditingController(text: item.note);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تعديل: ${item.nameArabic}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'الكمية (${CatalogUnit.arabicLabel(item.unit)})',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظة على السطر',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              final qty = double.tryParse(qtyCtrl.text.trim()) ?? item.qty;
              if (qty <= 0) return;
              await ref.read(cartRepositoryProvider).saveCartItem(
                    workshopId,
                    item.copyWith(qty: qty, note: noteCtrl.text.trim()),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddManualItemDialog(
    BuildContext context,
    String workshopId,
    List<CatalogItem> catalogItems,
  ) async {
    if (catalogItems.isEmpty) return;
    var selectedItem = catalogItems.first;
    final qtyCtrl = TextEditingController(text: '1');
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة صنف للسلة من الكتالوج'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedItem.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'الصنف',
                    border: OutlineInputBorder(),
                  ),
                  items: catalogItems
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text('${c.arabicName} (${c.code})'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() {
                        selectedItem =
                            catalogItems.firstWhere((c) => c.id == val);
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText:
                        'الكمية (${CatalogUnit.arabicLabel(selectedItem.unit)})',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final qty = double.tryParse(qtyCtrl.text.trim()) ?? 1.0;
                if (qty <= 0) return;
                await ref.read(cartRepositoryProvider).saveCartItem(
                      workshopId,
                      CartItem(
                        id: '',
                        itemId: selectedItem.id,
                        engineItemCode: selectedItem.engineItemCode,
                        nameArabic: selectedItem.arabicName,
                        qty: qty,
                        unit: selectedItem.unit,
                        category: selectedItem.categoryId,
                        sourceProjectId: widget.projectId ?? '',
                        note: noteCtrl.text.trim(),
                        profileCode: selectedItem.code,
                      ),
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('إضافة للسلة'),
            ),
          ],
        ),
      ),
    );
  }
}
