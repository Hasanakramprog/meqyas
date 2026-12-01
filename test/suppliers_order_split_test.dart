import 'package:flutter_test/flutter_test.dart';
import 'package:meqyas/features/cart/domain/cart_item.dart';
import 'package:meqyas/features/orders/data/purchase_order_pdf_generator.dart';
import 'package:meqyas/features/orders/domain/order_model.dart';
import 'package:meqyas/features/suppliers/domain/supplier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Supplier model & eligibility', () {
    test('serializes and deserializes type, status, multi-WhatsApp, region, GPS', () {
      const supplier = Supplier(
        id: 'sup_1',
        name: 'شركة المقياس للألمنيوم',
        whatsappPhones: ['966501111111', '966502222222'],
        region: 'الرياض — الصناعية الثانية',
        latitude: 24.7136,
        longitude: 46.6753,
        type: SupplierType.aluminum,
        status: SupplierStatus.pending,
        ownerUid: 'uid_abc',
        email: 'sup@meqyas.com',
      );

      final map = supplier.toMap();
      final decoded = Supplier.fromMap(map, docId: 'sup_1');

      expect(decoded.id, 'sup_1');
      expect(decoded.name, 'شركة المقياس للألمنيوم');
      expect(decoded.type, SupplierType.aluminum);
      expect(decoded.status, SupplierStatus.pending);
      expect(decoded.isPending, isTrue);
      expect(decoded.isActive, isFalse);
      expect(decoded.allWhatsappNumbers, ['966501111111', '966502222222']);
      expect(decoded.displayRegion, 'الرياض — الصناعية الثانية');
      expect(decoded.hasGpsLocation, isTrue);
      expect(decoded.latitude, closeTo(24.7136, 0.0001));
      expect(decoded.longitude, closeTo(46.6753, 0.0001));
      expect(decoded.ownerUid, 'uid_abc');
    });

    test('SupplierType eligibility matches aluminum, glass, and comprehensive', () {
      expect(SupplierType.comprehensive.suppliesAluminum, isTrue);
      expect(SupplierType.comprehensive.suppliesGlass, isTrue);

      expect(SupplierType.aluminum.suppliesAluminum, isTrue);
      expect(SupplierType.aluminum.suppliesGlass, isFalse);

      expect(SupplierType.glass.suppliesAluminum, isFalse);
      expect(SupplierType.glass.suppliesGlass, isTrue);
    });
  });

  group('Automatic order splitting & price-free formatting', () {
    test('CartItem partitions cleanly into Aluminum (+accessories/rubber) vs Glass', () {
      const items = [
        CartItem(
          id: '1',
          itemId: 'al_frame',
          nameArabic: 'إطار شباك 4500',
          qty: 5,
          unit: 'bar',
          category: 'aluminum',
          profileCode: 'AL-4500',
          color: 'أبيض',
          barLengthCm: 660,
        ),
        CartItem(
          id: '2',
          itemId: 'acc_handle',
          nameArabic: 'مقبض شباك',
          qty: 8,
          unit: 'piece',
          category: 'accessories',
        ),
        CartItem(
          id: '3',
          itemId: 'pl_gasket',
          nameArabic: 'كاوتشوك زجاج',
          qty: 2,
          unit: 'roll',
          category: 'plastic',
        ),
        CartItem(
          id: '4',
          itemId: 'gl_clear',
          nameArabic: 'زجاج شفاف 6 ملم',
          qty: 4.5,
          unit: 'm2',
          category: 'glass',
          glassType: 'شفاف (مفرد)',
          glassThicknessMm: 6,
          paneWidthCm: 85,
          paneHeightCm: 120,
          paneCount: 4,
        ),
      ];

      final aluminumPart = items.where((i) => !i.isGlassCategory).toList();
      final glassPart = items.where((i) => i.isGlassCategory).toList();

      expect(aluminumPart.length, 3);
      expect(glassPart.length, 1);
      expect(glassPart.first.paneCount, 4);
    });

    test('WhatsApp messages contain quantities & dimensions only (zero prices)', () {
      const alOrder = OrderModel(
        id: 'ord_al_1',
        orderNumber: 'AL-2026-ABCDEF',
        orderType: OrderType.aluminum,
        workshopId: 'ws_1',
        workshopName: 'ورشة النور',
        workshopPhone: '966551234567',
        supplierId: 'sup_al',
        supplierName: 'مورد الألمنيوم',
        idempotencyKey: 'idem_1',
        items: [
          OrderLineItem(
            itemId: 'al_1',
            nameArabic: 'حلق سحاب',
            category: 'aluminum',
            qty: 6,
            unit: 'bar',
            unitPrice: 120.0, // even if set, must NEVER appear in message
            profileCode: 'P-101',
            color: 'أبيض',
            barLengthCm: 660,
          ),
          OrderLineItem(
            itemId: 'gasket_1',
            nameArabic: 'كاوتشوك أسود',
            category: 'plastic',
            qty: 2,
            unit: 'roll',
          ),
        ],
      );

      final alMsg = alOrder.buildWhatsAppMessage(
        pdfDownloadUrl: 'https://example.com/order.pdf',
      );
      expect(alMsg, contains('طلبية ألمنيوم'));
      expect(alMsg, contains('P-101'));
      expect(alMsg, contains('أبيض'));
      expect(alMsg, contains('660'));
      expect(alMsg, contains('6 بار'));
      expect(alMsg, contains('كاوتشوك أسود'));
      expect(alMsg, contains('https://example.com/order.pdf'));
      expect(alMsg, isNot(contains('SAR')));
      expect(alMsg, isNot(contains('السعر')));
      expect(alMsg, isNot(contains('الإجمالي')));

      const glOrder = OrderModel(
        id: 'ord_gl_1',
        orderNumber: 'GL-2026-123456',
        orderType: OrderType.glass,
        workshopId: 'ws_1',
        workshopName: 'ورشة النور',
        workshopPhone: '966551234567',
        supplierId: 'sup_gl',
        supplierName: 'مورد الزجاج',
        idempotencyKey: 'idem_2',
        items: [
          OrderLineItem(
            itemId: 'gl_1',
            nameArabic: 'زجاج شفاف 6 ملم',
            category: 'glass',
            qty: 4.08,
            unit: 'm2',
            glassType: 'شفاف (دبل)',
            glassThicknessMm: 6,
            paneWidthCm: 85,
            paneHeightCm: 120,
            paneCount: 4,
          ),
        ],
      );

      final glMsg = glOrder.buildWhatsAppMessage();
      expect(glMsg, contains('طلبية زجاج'));
      expect(glMsg, contains('شفاف (دبل)'));
      expect(glMsg, contains('6 ملم'));
      expect(glMsg, contains('85×120'));
      expect(glMsg, contains('4 لوح'));
      expect(glMsg, isNot(contains('SAR')));
      expect(glMsg, isNot(contains('السعر')));

      final supplierChatUri = glOrder.buildSupplierToOwnerWhatsAppUri();
      expect(supplierChatUri, isNotNull);
      expect(supplierChatUri.toString(), startsWith('https://wa.me/966551234567'));
    });

    test('PDF generator produces valid non-empty bytes for both Aluminum and Glass orders', () async {
      const alOrder = OrderModel(
        id: 'ord_al_pdf',
        orderNumber: 'AL-2026-PDF001',
        orderType: OrderType.aluminum,
        workshopId: 'ws_1',
        workshopName: 'ورشة النور',
        supplierId: 'sup_1',
        supplierName: 'مورد شامل',
        idempotencyKey: 'idem_pdf_1',
        items: [
          OrderLineItem(
            itemId: 'al_1',
            nameArabic: 'حلق شباك',
            category: 'aluminum',
            qty: 4,
            unit: 'bar',
            profileCode: 'AL-200',
            color: 'برونز',
            barLengthCm: 660,
          ),
          OrderLineItem(
            itemId: 'acc_1',
            nameArabic: 'مقبض ألمنيوم',
            category: 'accessories',
            qty: 10,
            unit: 'piece',
          ),
        ],
      );

      const glOrder = OrderModel(
        id: 'ord_gl_pdf',
        orderNumber: 'GL-2026-PDF002',
        orderType: OrderType.glass,
        workshopId: 'ws_1',
        workshopName: 'ورشة النور',
        supplierId: 'sup_2',
        supplierName: 'مصنع الزجاج',
        idempotencyKey: 'idem_pdf_2',
        items: [
          OrderLineItem(
            itemId: 'gl_1',
            nameArabic: 'زجاج عاكس 6 ملم',
            category: 'glass',
            qty: 3.6,
            unit: 'm2',
            glassType: 'عاكس (مفرد)',
            glassThicknessMm: 6,
            paneWidthCm: 90,
            paneHeightCm: 100,
            paneCount: 4,
          ),
        ],
      );

      final alPdf =
          await PurchaseOrderPdfGenerator.generatePurchaseOrderPdf(alOrder);
      final glPdf =
          await PurchaseOrderPdfGenerator.generatePurchaseOrderPdf(glOrder);

      expect(alPdf.length, greaterThan(1000));
      expect(glPdf.length, greaterThan(1000));
    });
  });
}
