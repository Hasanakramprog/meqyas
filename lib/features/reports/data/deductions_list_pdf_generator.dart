import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:maqyas_engine/maqyas_engine.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../projects/domain/models/project.dart';
import '../../projects/domain/models/project_unit.dart';

/// Generates the Workshop Notebook "قائمة التخسيمات" A4 Landscape RTL PDF:
/// one row per project unit, one column per profile + screen + glass dimensions,
/// matching the exact workshop table format.
class DeductionsListPdfGenerator {
  static const List<({String code, String label})> _standardProfileColumns = [
    (code: 'side', label: 'جنب'),
    (code: 'track', label: 'سكة'),
    (code: 'handle', label: 'مسكة'),
    (code: 'shankal', label: 'شنكل'),
    (code: 'kaab', label: 'كعب'),
    (code: 'u_profile', label: 'يو'),
    (code: 'screen_vertical', label: 'منخل طول'),
    (code: 'screen_horizontal', label: 'منخل عرض'),
  ];

  static Future<Uint8List> generate({
    required String workshopName,
    required String projectName,
    required List<ProjectUnit> units,
    required ProjectDefaults projectDefaults,
    required List<CalculationRule> workshopRules,
    Map<String, String> itemTypeNamesAr = const {},
    PdfPageFormat? pageFormat,
    DateTime? date,
  }) async {
    final pdf = pw.Document();
    final effectiveFormat = pageFormat ?? PdfPageFormat.a4.landscape;

    // 1. Load offline Arabic Cairo fonts
    pw.Font fontRegular;
    pw.Font fontBold;
    try {
      final regData = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
      final boldData = await rootBundle.load('assets/fonts/Cairo-Bold.ttf');
      fontRegular = pw.Font.ttf(regData);
      fontBold = pw.Font.ttf(boldData);
    } catch (_) {
      fontRegular = await PdfGoogleFonts.cairoRegular();
      fontBold = await PdfGoogleFonts.cairoBold();
    }

    final theme = pw.ThemeData.withFont(base: fontRegular, bold: fontBold);
    final formattedDate =
        DateFormat('yyyy/MM/dd').format(date ?? DateTime.now());
    final resolvedProjectName =
        projectName.trim().isNotEmpty ? projectName.trim() : 'مشروع بدون اسم';

    // 2. Calculate each unit's effective cuts & glass
    final rowResults = <_UnitRowData>[];
    final hasBuiltInUnits =
        units.any((u) => u.unitType == 'window' || u.unitType == 'facade');
    final customColumnsMap = <String, String>{};
    final standardCodes = _standardProfileColumns.map((c) => c.code).toSet();

    for (var i = 0; i < units.length; i++) {
      final u = units[i];
      final effectiveRules = ProjectUnit.resolveEffectiveRules(
        workshopRules,
        projectDefaults: projectDefaults,
        unitRuleOverrides: u.unitRuleOverrides,
      );
      final engine = CalculatorEngine(rules: effectiveRules);
      final calc = engine.calculate(u.toEngineSpec(projectDefaults));

      final piecesByCode = <String, ({double lengthCm, int totalQty})>{};
      for (final p in calc.pieces) {
        final totalQty = p.quantity * u.quantity;
        if (totalQty <= 0) continue;
        final existing = piecesByCode[p.itemCode];
        if (existing == null) {
          piecesByCode[p.itemCode] = (
            lengthCm: p.lengthCm,
            totalQty: totalQty,
          );
        } else {
          piecesByCode[p.itemCode] = (
            lengthCm: existing.lengthCm,
            totalQty: existing.totalQty + totalQty,
          );
        }

        if (!standardCodes.contains(p.itemCode) &&
            !customColumnsMap.containsKey(p.itemCode)) {
          customColumnsMap[p.itemCode] =
              p.nameArabic.trim().isNotEmpty ? p.nameArabic.trim() : p.itemCode;
        }
      }

      rowResults.add(
        _UnitRowData(
          index: i + 1,
          unit: u,
          calc: calc,
          piecesByCode: piecesByCode,
        ),
      );
    }

    // 3. Build ordered RTL columns (rightmost first in logical RTL order)
    final profileCols = <({String code, String label})>[
      if (hasBuiltInUnits) ..._standardProfileColumns,
      for (final e in customColumnsMap.entries)
        (code: e.key, label: e.value),
    ];

    // Visual RTL order:
    // Rightmost -> # / الوحدة | العدد | [profile columns...] | زجاج عرض | زجاج ارتفاع <- Leftmost
    // Because pw.Table lays out children left-to-right, we reverse into L-to-R order.
    final logicalHeaders = <String>[
      '# / الوحدة',
      'العدد',
      for (final c in profileCols) c.label,
      'زجاج عرض',
      'زجاج ارتفاع',
    ];
    final visualHeaders = logicalHeaders.reversed.toList();

    final colCount = visualHeaders.length;
    final columnWidths = <int, pw.TableColumnWidth>{};
    for (var i = 0; i < colCount; i++) {
      if (i == colCount - 1) {
        // Rightmost column: # / الوحدة
        columnWidths[i] = const pw.FlexColumnWidth(2.1);
      } else if (i == colCount - 2) {
        // العدد
        columnWidths[i] = const pw.FlexColumnWidth(0.8);
      } else if (i == 0) {
        // Leftmost column: زجاج ارتفاع (includes thickness badge)
        columnWidths[i] = const pw.FlexColumnWidth(1.35);
      } else {
        columnWidths[i] = const pw.FlexColumnWidth(1.1);
      }
    }

    final headerBg = PdfColor.fromHex('#EDF2F7');
    final unitCellBg = PdfColor.fromHex('#F1F5F9');
    final borderColor = PdfColor.fromHex('#CBD5E1');
    final darkInk = PdfColor.fromHex('#0F172A');
    final mutedInk = PdfColor.fromHex('#475569');
    final lightInk = PdfColor.fromHex('#64748B');

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          theme: theme,
          textDirection: pw.TextDirection.rtl,
          pageFormat: effectiveFormat,
          margin: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        ),
        footer: (context) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'صفحة ${context.pageNumber} من ${context.pagesCount}',
                style: pw.TextStyle(fontSize: 8, color: lightInk),
              ),
              pw.Text(
                '${workshopName.isNotEmpty ? "$workshopName - " : ""}$formattedDate',
                style: pw.TextStyle(fontSize: 8, color: lightInk),
              ),
            ],
          ),
        ),
        build: (context) => [
          // ── Header Title & Subtitles ──────────────────────────────────
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Text(
                'قائمة التخسيمات',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 17,
                  fontWeight: pw.FontWeight.bold,
                  color: darkInk,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                '$resolvedProjectName  -  جميع المقاسات بالسنتيمتر',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: mutedInk,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                'المقاس هو طول القطعة النهائي بعد التخسيم. العدد تحت كل مقاس هو إجمالي القطع لهذا السطر، ويشمل عدد الوحدات. العلامة (-) تعني لا توجد قطعة مطلوبة أو أن القياس غير مكتمل.',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(fontSize: 8, color: lightInk),
              ),
            ],
          ),
          pw.SizedBox(height: 10),

          // ── Main Matrix Table ─────────────────────────────────────────
          pw.Table(
            border: pw.TableBorder.all(color: borderColor, width: 0.7),
            columnWidths: columnWidths,
            defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
            children: [
              // Header Row
              pw.TableRow(
                repeat: true,
                decoration: pw.BoxDecoration(color: headerBg),
                children: visualHeaders
                    .map(
                      (h) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 7,
                        ),
                        child: pw.Text(
                          h,
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: darkInk,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),

              // Unit Rows
              ...rowResults.map((row) {
                final u = row.unit;
                final typeLabel = itemTypeNamesAr[u.unitType] ??
                    ProjectUnit.unitTypeLabelAr(u.unitType);
                final glazingLabel =
                    u.effectiveGlazingMode(projectDefaults) == 'double'
                        ? 'دبل'
                        : 'مفرد';
                final colorLabel =
                    _colorLabelAr(u.effectiveColor(projectDefaults));

                final glass = row.calc.glass;
                final totalGlassPanes = glass.quantity * u.quantity;
                final hasGlass = glass.paneWidthCm > 0 &&
                    glass.paneHeightCm > 0 &&
                    totalGlassPanes > 0;
                final thicknessStr =
                    _fmtNum(u.effectiveGlassThicknessMm(projectDefaults));

                final logicalCells = <pw.Widget>[
                  // # / الوحدة
                  pw.Container(
                    color: unitCellBg,
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 8,
                    ),
                    child: pw.Column(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: [
                        pw.Text(
                          '${row.index}. ${u.name}',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: darkInk,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '$typeLabel - $glazingLabel - $colorLabel',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(fontSize: 7.5, color: mutedInk),
                        ),
                      ],
                    ),
                  ),

                  // العدد
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: pw.Text(
                      '${u.quantity}',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        color: darkInk,
                      ),
                    ),
                  ),

                  // Profile Columns
                  for (final col in profileCols)
                    _buildMeasureCell(
                      data: row.piecesByCode[col.code],
                      darkInk: darkInk,
                      lightInk: lightInk,
                    ),

                  // زجاج عرض
                  _buildRawMeasureCell(
                    valueText: hasGlass ? _fmtNum(glass.paneWidthCm) : '-',
                    subText: hasGlass ? 'عدد $totalGlassPanes' : null,
                    darkInk: darkInk,
                    lightInk: lightInk,
                  ),

                  // زجاج ارتفاع
                  _buildRawMeasureCell(
                    valueText: hasGlass ? _fmtNum(glass.paneHeightCm) : '-',
                    subText: hasGlass
                        ? 'عدد $totalGlassPanes - $thicknessStr ملم'
                        : null,
                    darkInk: darkInk,
                    lightInk: lightInk,
                  ),
                ];

                return pw.TableRow(
                  children: logicalCells.reversed.toList(),
                );
              }),
            ],
          ),

          pw.SizedBox(height: 10),

          // ── Workshop Footer Notes (matches reference format) ──────────
          pw.Text(
            'قطع المنخل: قص 45 درجة على المقاس الخارجي. سائر البروفيلات: قص مستقيم 90 درجة. الزجاج: العرض والارتفاع لكل قطعة، السماكة حسب اختيار الوحدة، وقطعتان لكل وحدة. سماكة قصة المنشار وتسوية القضيب تحسبان في خطة القص، ولا تضافان إلى المقاسات هنا.',
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(fontSize: 7.8, color: lightInk, height: 1.45),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildMeasureCell({
    required ({double lengthCm, int totalQty})? data,
    required PdfColor darkInk,
    required PdfColor lightInk,
  }) {
    if (data == null || data.lengthCm <= 0 || data.totalQty <= 0) {
      return _buildRawMeasureCell(
        valueText: '-',
        subText: null,
        darkInk: darkInk,
        lightInk: lightInk,
      );
    }
    return _buildRawMeasureCell(
      valueText: _fmtNum(data.lengthCm),
      subText: 'عدد ${data.totalQty}',
      darkInk: darkInk,
      lightInk: lightInk,
    );
  }

  static pw.Widget _buildRawMeasureCell({
    required String valueText,
    required String? subText,
    required PdfColor darkInk,
    required PdfColor lightInk,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 7),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        children: [
          pw.Text(
            valueText,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: valueText == '-' ? lightInk : darkInk,
            ),
          ),
          if (subText != null) ...[
            pw.SizedBox(height: 2),
            pw.Text(
              subText,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 7.2, color: lightInk),
            ),
          ],
        ],
      ),
    );
  }

  static String _fmtNum(double v) {
    if ((v - v.roundToDouble()).abs() < 0.001) {
      return v.round().toString();
    }
    final twoDec = v.toStringAsFixed(2);
    if (twoDec.endsWith('0')) {
      return v.toStringAsFixed(1);
    }
    return twoDec;
  }

  static String _colorLabelAr(String color) {
    switch (color.trim().toLowerCase()) {
      case 'white':
        return 'أبيض';
      case 'black':
        return 'أسود';
      case 'champagne':
        return 'شمبانيا';
      case 'bronze':
        return 'برونزي';
      case 'grey':
      case 'gray':
        return 'رمادي';
      case 'wood':
        return 'خشبي';
      default:
        return color.isEmpty ? 'أبيض' : color;
    }
  }
}

class _UnitRowData {
  const _UnitRowData({
    required this.index,
    required this.unit,
    required this.calc,
    required this.piecesByCode,
  });

  final int index;
  final ProjectUnit unit;
  final CalculationResult calc;
  final Map<String, ({double lengthCm, int totalQty})> piecesByCode;
}
