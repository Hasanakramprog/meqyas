import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../../suppliers/domain/supplier.dart';
import '../domain/order_model.dart';
import 'orders_repository.dart';
import 'purchase_order_pdf_generator.dart';

class DispatchedOrderEntry {
  final OrderModel order;
  final Supplier supplier;
  final Uint8List pdfBytes;
  final String pdfDownloadUrl;

  const DispatchedOrderEntry({
    required this.order,
    required this.supplier,
    required this.pdfBytes,
    required this.pdfDownloadUrl,
  });
}

/// Handles generating no-price order PDFs, uploading to Firebase Storage,
/// and dispatching to ALL registered WhatsApp numbers of the SELECTED supplier only.
class WhatsAppOrderDispatcher {
  const WhatsAppOrderDispatcher._();

  static Future<DispatchedOrderEntry> prepareAndUploadPdf({
    required OrderModel order,
    required Supplier supplier,
    required OrdersRepository ordersRepository,
  }) async {
    final pdfBytes =
        await PurchaseOrderPdfGenerator.generatePurchaseOrderPdf(order);

    var downloadUrl = '';
    try {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('order_pdfs/${order.workshopId}/${order.id}.pdf');
      await storageRef.putData(
        pdfBytes,
        SettableMetadata(contentType: 'application/pdf'),
      );
      downloadUrl = await storageRef.getDownloadURL();
      await ordersRepository.updateOrderPdfUrl(order.id, downloadUrl);
    } catch (e) {
      debugPrint('Order PDF Storage upload fallback (will still share locally): $e');
    }

    return DispatchedOrderEntry(
      order: order,
      supplier: supplier,
      pdfBytes: pdfBytes,
      pdfDownloadUrl: downloadUrl,
    );
  }

  static Future<bool> openWhatsAppForNumber({
    required OrderModel order,
    required String rawPhone,
    String? pdfDownloadUrl,
  }) async {
    final uri = order.buildWhatsAppUri(
      rawPhone,
      pdfDownloadUrl: pdfDownloadUrl,
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> sharePdfFile({
    required OrderModel order,
    required Uint8List pdfBytes,
  }) async {
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: '${order.orderNumber}.pdf',
    );
  }

  /// Displays a post-send dispatch sheet confirming the split order(s) were saved
  /// to the selected supplier(s)' in-app accounts, with 1-tap WhatsApp send
  /// for EVERY registered WhatsApp number of the selected supplier(s) + direct PDF share.
  static Future<void> showDispatchDialog({
    required BuildContext context,
    required List<DispatchedOrderEntry> entries,
    required VoidCallback onViewOrders,
  }) async {
    final sentNumbers = <String>{};

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppColors.success),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('تم إرسال الطلبية لحساب المورد بنجاح'),
                  ),
                ],
              ),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Text(
                          '1. ظهرت الطلبية الآن داخل التطبيق في حساب المورد المختار.\n2. اضغط أدناه لإرسال ملف PDF على كل أرقام واتساب المورد المختار.',
                          style: TextStyle(fontSize: 12.5, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (final entry in entries) ...[
                        Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      entry.order.orderType == OrderType.glass
                                          ? Icons.window_rounded
                                          : Icons.view_in_ar_rounded,
                                      size: 20,
                                      color: AppColors.amberPrimary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${entry.order.orderType.arabicLabel} (${entry.order.orderNumber})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'المورد المختار: ${entry.supplier.name}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.slate400,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (entry.supplier.allWhatsappNumbers.isEmpty)
                                  const Text(
                                    'لا توجد أرقام واتساب مسجلة لهذا المورد.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.error,
                                    ),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final phone
                                          in entry.supplier.allWhatsappNumbers)
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: sentNumbers.contains(
                                                    '${entry.order.id}:$phone')
                                                ? AppColors.success
                                                : null,
                                          ),
                                          icon: Icon(
                                            sentNumbers.contains(
                                                    '${entry.order.id}:$phone')
                                                ? Icons.done_all_rounded
                                                : Icons.chat_rounded,
                                            size: 16,
                                          ),
                                          label: Text('واتساب: $phone'),
                                          onPressed: () async {
                                            await openWhatsAppForNumber(
                                              order: entry.order,
                                              rawPhone: phone,
                                              pdfDownloadUrl:
                                                  entry.pdfDownloadUrl,
                                            );
                                            setDialogState(() {
                                              sentNumbers.add(
                                                '${entry.order.id}:$phone',
                                              );
                                            });
                                          },
                                        ),
                                    ],
                                  ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.picture_as_pdf_rounded,
                                    size: 16,
                                    color: AppColors.error,
                                  ),
                                  label: const Text(
                                    'مشاركة ملف PDF مباشرة (لإرفاقه في واتساب)',
                                  ),
                                  onPressed: () => sharePdfFile(
                                    order: entry.order,
                                    pdfBytes: entry.pdfBytes,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('إغلاق'),
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.receipt_long_rounded, size: 17),
                  label: const Text('عرض طلباتي'),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    onViewOrders();
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
