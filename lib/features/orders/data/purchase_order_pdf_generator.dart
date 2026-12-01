import 'package:flutter/services.dart';
import 'package:intl/intl.dart' as intl;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../catalog/domain/catalog_item.dart';
import '../../requirements/domain/requirement_line.dart';
import '../domain/order_model.dart';

class PurchaseOrderPdfGenerator {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;

  static Future<void> _ensureFontsLoaded() async {
    if (_regularFont != null && _boldFont != null) return;
    final regularData = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
    _regularFont = pw.Font.ttf(regularData);
    _boldFont = pw.Font.ttf(boldData);
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  /// Generates a strictly price-free Arabic RTL Order PDF (Spec §4).
  /// Supports dedicated layouts for Aluminum Orders (profiles + accessories + rubber)
  /// and Glass Orders (type, thickness, dimensions, pane count).
  static Future<Uint8List> generatePurchaseOrderPdf(OrderModel order) async {
    await _ensureFontsLoaded();
    final regular = _regularFont!;
    final bold = _boldFont!;

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regular,
        bold: bold,
      ),
    );

    final dateStr = intl.DateFormat('yyyy-MM-dd HH:mm').format(
      order.createdAt ?? DateTime.now(),
    );

    final isGlassOrder = order.orderType == OrderType.glass;
    final titleText = isGlassOrder
        ? 'طلبية توريد زجاج (بدون أسعار)'
        : 'طلبية توريد ألمنيوم وإكسسوارات وكاوتشوك (بدون أسعار)';

    final profiles =
        order.items.where((i) => i.isAluminumProfile).toList();
    final extras =
        order.items.where((i) => !i.isAluminumProfile).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        margin: const pw.EdgeInsets.all(26),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'تطبيق مقياس لإدارة ورش الألمنيوم والزجاج — الكميات والمقاسات فقط (الأسعار والحسابات خارج التطبيق) — صفحة ${context.pageNumber} من ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
        ),
        build: (context) => [
          // Header Banner
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: PdfColors.blueGrey900,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        titleText,
                        style: pw.TextStyle(
                          font: bold,
                          fontSize: 14,
                          color: PdfColors.amber300,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        'الورشة الطالبة: ${order.workshopName.isNotEmpty ? order.workshopName : "ورشة العمل"}',
                        style: const pw.TextStyle(
                          fontSize: 11,
                          color: PdfColors.white,
                        ),
                      ),
                      if (order.projectName.isNotEmpty)
                        pw.Text(
                          'المشروع: ${order.projectName}',
                          style: const pw.TextStyle(
                            fontSize: 10.5,
                            color: PdfColors.amber100,
                          ),
                        ),
                      if (order.workshopLocation.isNotEmpty ||
                          order.workshopPhone.isNotEmpty)
                        pw.Text(
                          [
                            if (order.workshopLocation.isNotEmpty)
                              order.workshopLocation,
                            if (order.workshopPhone.isNotEmpty)
                              'هاتف: ${order.workshopPhone}',
                          ].join(' • '),
                          style: const pw.TextStyle(
                            fontSize: 9.5,
                            color: PdfColors.grey300,
                          ),
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 12),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'رقم الطلبية: ${order.orderNumber}',
                      style: pw.TextStyle(
                        font: bold,
                        fontSize: 11.5,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'التاريخ: $dateStr',
                      style: const pw.TextStyle(
                        fontSize: 9.5,
                        color: PdfColors.grey300,
                      ),
                    ),
                    pw.Text(
                      'النوع: ${order.orderType.arabicLabel}',
                      style: pw.TextStyle(
                        font: bold,
                        fontSize: 10,
                        color: PdfColors.amber200,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // Supplier Box
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'السادة / المورد: ${order.supplierName.isNotEmpty ? order.supplierName : order.supplierId}',
                  style: pw.TextStyle(font: bold, fontSize: 11.5),
                ),
                pw.Text(
                  'عدد البنود: ${order.items.length}',
                  style: pw.TextStyle(font: bold, fontSize: 10.5),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),

          if (isGlassOrder) ...[
            // Glass Order Table (النوع، السماكة، المقاسات، العدد)
            pw.Text(
              'تفاصيل طلبية الزجاج',
              style: pw.TextStyle(font: bold, fontSize: 12),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              context: context,
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey200),
              headerStyle: pw.TextStyle(font: bold, fontSize: 9.5),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              cellAlignment: pw.Alignment.centerRight,
              headers: [
                'ملاحظات',
                'العدد',
                'المقاسات (عرض × ارتفاع سم)',
                'السماكة (ملم)',
                'نوع الزجاج',
                '#',
              ],
              data: List.generate(order.items.length, (index) {
                final item = order.items[index];
                final typeStr = item.glassType.isNotEmpty
                    ? item.glassType
                    : item.nameArabic;
                final thickStr = item.glassThicknessMm > 0
                    ? '${_fmt(item.glassThicknessMm)} ملم'
                    : '-';
                final dimsStr = (item.paneWidthCm > 0 && item.paneHeightCm > 0)
                    ? '${_fmt(item.paneWidthCm)} × ${_fmt(item.paneHeightCm)} سم'
                    : '-';
                final countStr = item.paneCount > 0
                    ? '${item.paneCount} لوح'
                    : '${_fmt(item.qty)} ${CatalogUnit.arabicLabel(item.unit)}';
                return [
                  item.note.isEmpty ? '-' : item.note,
                  countStr,
                  dimsStr,
                  thickStr,
                  typeStr,
                  '${index + 1}',
                ];
              }),
            ),
          ] else ...[
            // Aluminum Order Section 1: Aluminum Profiles (رقم البروفيل، اللون، الطول، عدد البارات)
            if (profiles.isNotEmpty) ...[
              pw.Text(
                'أولاً: بروفيلات الألمنيوم',
                style: pw.TextStyle(font: bold, fontSize: 12),
              ),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                context: context,
                border:
                    pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                headerStyle: pw.TextStyle(font: bold, fontSize: 9.5),
                cellStyle: const pw.TextStyle(fontSize: 9.5),
                cellAlignment: pw.Alignment.centerRight,
                headers: [
                  'ملاحظات',
                  'عدد البارات',
                  'الطول (سم)',
                  'اللون',
                  'رقم البروفيل',
                  'اسم البروفيل',
                  '#',
                ],
                data: List.generate(profiles.length, (index) {
                  final item = profiles[index];
                  final codeStr = item.profileCode.isNotEmpty
                      ? item.profileCode
                      : item.itemId;
                  final colorStr =
                      item.color.isNotEmpty ? item.color : '-';
                  final lenStr = item.barLengthCm > 0
                      ? '${_fmt(item.barLengthCm)} سم'
                      : '660 سم';
                  return [
                    item.note.isEmpty ? '-' : item.note,
                    '${_fmt(item.qty)} بار',
                    lenStr,
                    colorStr,
                    codeStr,
                    item.nameArabic,
                    '${index + 1}',
                  ];
                }),
              ),
              pw.SizedBox(height: 14),
            ],

            // Aluminum Order Section 2: Accessories & Rubber/Gaskets
            if (extras.isNotEmpty) ...[
              pw.Text(
                'ثانياً: الإكسسوارات والكاوتشوك واللوازم',
                style: pw.TextStyle(font: bold, fontSize: 12),
              ),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                context: context,
                border:
                    pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                headerStyle: pw.TextStyle(font: bold, fontSize: 9.5),
                cellStyle: const pw.TextStyle(fontSize: 9.5),
                cellAlignment: pw.Alignment.centerRight,
                headers: [
                  'ملاحظات',
                  'الكمية',
                  'الوحدة',
                  'التصنيف',
                  'الصنف',
                  '#',
                ],
                data: List.generate(extras.length, (index) {
                  final item = extras[index];
                  return [
                    item.note.isEmpty ? '-' : item.note,
                    _fmt(item.qty),
                    CatalogUnit.arabicLabel(item.unit),
                    RequirementLine.categoryLabelArabic(item.category),
                    item.nameArabic,
                    '${index + 1}',
                  ];
                }),
              ),
            ],
          ],

          if (order.notes.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                'ملاحظات الورشة: ${order.notes}',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }
}
