import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../catalog/domain/catalog_item.dart';
import '../../requirements/domain/requirement_line.dart';
import '../../suppliers/data/suppliers_repository.dart';
import '../data/orders_repository.dart';
import '../data/purchase_order_pdf_generator.dart';
import '../domain/order_model.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _isPdfBusy = false;

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Future<void> _downloadOrPrintPdf(OrderModel order) async {
    setState(() => _isPdfBusy = true);
    try {
      final bytes =
          await PurchaseOrderPdfGenerator.generatePurchaseOrderPdf(order);
      await Printing.layoutPdf(
        name: '${order.orderNumber}.pdf',
        onLayout: (_) async => bytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إنشاء ملف PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPdfBusy = false);
    }
  }

  Future<void> _sharePdfFile(OrderModel order) async {
    setState(() => _isPdfBusy = true);
    try {
      final bytes =
          await PurchaseOrderPdfGenerator.generatePurchaseOrderPdf(order);
      await Printing.sharePdf(
        bytes: bytes,
        filename: '${order.orderNumber}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر مشاركة ملف PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPdfBusy = false);
    }
  }

  Future<void> _openWhatsAppUri(Uri uri) async {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح تطبيق واتساب على هذا الجهاز')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));
    final currentUser = ref.watch(currentUserProvider).value;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تفاصيل الطلبية'),
        ),
        body: orderAsync.when(
          data: (order) {
            if (order == null) {
              return const Center(child: Text('الطلبية غير موجودة'));
            }

            final supplier =
                ref.watch(supplierByIdProvider(order.supplierId)).value;
            final whatsappNumbers = supplier?.allWhatsappNumbers ?? const [];
            final isSupplier = currentUser?.role == UserRole.supplier;
            final isGlass = order.orderType == OrderType.glass;
            final dateStr = order.createdAt != null
                ? intl.DateFormat('yyyy-MM-dd HH:mm').format(order.createdAt!)
                : '';

            final profiles =
                order.items.where((i) => i.isAluminumProfile).toList();
            final extras =
                order.items.where((i) => !i.isAluminumProfile).toList();

            final ownerWhatsappUri = order.buildSupplierToOwnerWhatsAppUri();

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // 1. Order Header Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${order.orderType.arabicLabel} — ${order.orderNumber}',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'الورشة: ${order.workshopName.isNotEmpty ? order.workshopName : "ورشة ألمنيوم"}  •  المورد: ${order.supplierName}',
                                  style: const TextStyle(
                                    color: AppColors.slate400,
                                    fontSize: 13,
                                  ),
                                ),
                                if (order.projectName.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'المشروع: ${order.projectName}',
                                    style: const TextStyle(
                                      color: AppColors.amberPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                if (order.workshopLocation.isNotEmpty ||
                                    order.workshopPhone.isNotEmpty ||
                                    dateStr.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      if (order.workshopLocation.isNotEmpty)
                                        'الموقع: ${order.workshopLocation}',
                                      if (order.workshopPhone.isNotEmpty)
                                        'هاتف الورشة: ${order.workshopPhone}',
                                      if (dateStr.isNotEmpty) 'التاريخ: $dateStr',
                                    ].join(' • '),
                                    style: const TextStyle(
                                      color: AppColors.slate400,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: (isGlass
                                        ? AppColors.glassBlue
                                        : AppColors.amberPrimary)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                order.orderType.arabicLabel,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: isGlass
                                      ? AppColors.glassBlue
                                      : AppColors.amberPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Read-only / No-price notice
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.glassBlue.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isSupplier
                                ? 'هذه الطلبية للعرض فقط (بدون أسعار). يمكنك تحميل ملف PDF أو التواصل مباشرة مع صاحب الورشة عبر واتساب.'
                                : 'الطلبية مرسلة بالكميات والمقاسات فقط بدون أسعار. الأسعار والحسابات تتم خارج التطبيق.',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),

                        if (order.notes.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.amberPrimary
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ملاحظات الورشة: ${order.notes}',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        ],
                        const Divider(height: 24),

                        // Action Buttons (Read-Only for Supplier: Download PDF + Chat Owner on WhatsApp)
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            ElevatedButton.icon(
                              icon: _isPdfBusy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.picture_as_pdf_rounded,
                                      size: 18),
                              label: const Text('تحميل / طباعة PDF'),
                              onPressed: _isPdfBusy
                                  ? null
                                  : () => _downloadOrPrintPdf(order),
                            ),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.share_rounded, size: 17),
                              label: const Text('مشاركة ملف PDF'),
                              onPressed: _isPdfBusy
                                  ? null
                                  : () => _sharePdfFile(order),
                            ),
                            if (isSupplier && ownerWhatsappUri != null)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  foregroundColor: Colors.white,
                                ),
                                icon: const Icon(Icons.chat_rounded, size: 18),
                                label: Text(
                                  'تواصل مع الورشة واتساب (${order.workshopPhone})',
                                ),
                                onPressed: () =>
                                    _openWhatsAppUri(ownerWhatsappUri),
                              ),
                            if (!isSupplier)
                              for (final wa in whatsappNumbers)
                                OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.chat_rounded,
                                    size: 17,
                                    color: AppColors.success,
                                  ),
                                  label: Text('إرسال للمورد واتساب ($wa)'),
                                  onPressed: () => _openWhatsAppUri(
                                    order.buildWhatsAppUri(wa),
                                  ),
                                ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Order Line Items (Quantities & Dimensions ONLY — NO prices)
                if (isGlass) ...[
                  Text(
                    'بنود طلبية الزجاج (${order.items.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...order.items.asMap().entries.map((entry) {
                    final idx = entry.key + 1;
                    final item = entry.value;
                    final typeStr = item.glassType.isNotEmpty
                        ? item.glassType
                        : item.nameArabic;
                    final thickStr = item.glassThicknessMm > 0
                        ? '${_fmt(item.glassThicknessMm)} ملم'
                        : '-';
                    final dimsStr =
                        (item.paneWidthCm > 0 && item.paneHeightCm > 0)
                            ? '${_fmt(item.paneWidthCm)} × ${_fmt(item.paneHeightCm)} سم'
                            : '-';
                    final countStr = item.paneCount > 0
                        ? '${item.paneCount} لوح'
                        : '${_fmt(item.qty)} ${CatalogUnit.arabicLabel(item.unit)}';

                    return _buildReadOnlyItemCard(
                      isDark: isDark,
                      index: idx,
                      title: typeStr,
                      badges: [
                        'السماكة: $thickStr',
                        'المقاسات: $dimsStr',
                        'العدد: $countStr',
                      ],
                      note: item.note,
                    );
                  }),
                ] else ...[
                  if (profiles.isNotEmpty) ...[
                    Text(
                      'أولاً: بروفيلات الألمنيوم (${profiles.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...profiles.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final item = entry.value;
                      final codeStr = item.profileCode.isNotEmpty
                          ? item.profileCode
                          : item.itemId;
                      final colorStr =
                          item.color.isNotEmpty ? item.color : '-';
                      final lenStr = item.barLengthCm > 0
                          ? '${_fmt(item.barLengthCm)} سم'
                          : '660 سم';

                      return _buildReadOnlyItemCard(
                        isDark: isDark,
                        index: idx,
                        title: item.nameArabic,
                        badges: [
                          'رقم البروفيل: $codeStr',
                          'اللون: $colorStr',
                          'الطول: $lenStr',
                          'عدد البارات: ${_fmt(item.qty)} بار',
                        ],
                        note: item.note,
                      );
                    }),
                    const SizedBox(height: 14),
                  ],
                  if (extras.isNotEmpty) ...[
                    Text(
                      'ثانياً: الإكسسوارات والكاوتشوك واللوازم (${extras.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...extras.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final item = entry.value;
                      return _buildReadOnlyItemCard(
                        isDark: isDark,
                        index: idx,
                        title: item.nameArabic,
                        badges: [
                          'التصنيف: ${RequirementLine.categoryLabelArabic(item.category)}',
                          'الكمية: ${_fmt(item.qty)} ${CatalogUnit.arabicLabel(item.unit)}',
                        ],
                        note: item.note,
                      );
                    }),
                  ],
                ],
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('خطأ في تحميل الطلبية: $e')),
        ),
      ),
    );
  }

  Widget _buildReadOnlyItemCard({
    required bool isDark,
    required int index,
    required String title,
    required List<String> badges,
    required String note,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor:
                      AppColors.amberPrimary.withValues(alpha: 0.16),
                  child: Text(
                    '$index',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.amberPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: badges
                  .map(
                    (b) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkSurface
                            : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Text(
                        b,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'ملاحظة: $note',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.slate400,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
