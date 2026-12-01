import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderType {
  aluminum,
  glass;

  String get arabicLabel {
    switch (this) {
      case OrderType.aluminum:
        return 'طلبية ألمنيوم';
      case OrderType.glass:
        return 'طلبية زجاج';
    }
  }

  static OrderType fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'glass':
        return OrderType.glass;
      case 'aluminum':
      default:
        return OrderType.aluminum;
    }
  }
}

enum OrderStatus {
  draft,
  sent,
  quoted,
  confirmed,
  preparing,
  completed,
  cancelled;

  String get arabicLabel {
    switch (this) {
      case OrderStatus.draft:
        return 'مسودة';
      case OrderStatus.sent:
        return 'مُرسلة للمورد';
      case OrderStatus.quoted:
        return 'تم التسعير والرد من المورد';
      case OrderStatus.confirmed:
        return 'معتمد ومؤكد';
      case OrderStatus.preparing:
        return 'قيد التجهيز';
      case OrderStatus.completed:
        return 'مكتمل ومُسلّم';
      case OrderStatus.cancelled:
        return 'ملغي';
    }
  }

  static OrderStatus fromString(String? value) {
    for (final s in OrderStatus.values) {
      if (s.name == value) return s;
    }
    return OrderStatus.sent;
  }
}

class OrderLineItem {
  final String itemId;
  final String nameArabic;
  final String category;
  final double requestedQty;
  final double qty;
  final bool isAvailable;
  final String unit;
  final double unitPrice;
  final String projectId;
  final String projectName;
  final String unitId;
  final String note;
  final String supplierNote;

  // Structured Aluminum fields (Spec §4)
  final String profileCode;
  final String color;
  final double barLengthCm;

  // Structured Glass fields (Spec §4)
  final String glassType;
  final double glassThicknessMm;
  final double paneWidthCm;
  final double paneHeightCm;
  final int paneCount;

  const OrderLineItem({
    required this.itemId,
    required this.nameArabic,
    this.category = 'aluminum',
    double? requestedQty,
    required this.qty,
    this.isAvailable = true,
    required this.unit,
    this.unitPrice = 0.0,
    this.projectId = '',
    this.projectName = '',
    this.unitId = '',
    this.note = '',
    this.supplierNote = '',
    this.profileCode = '',
    this.color = '',
    this.barLengthCm = 0.0,
    this.glassType = '',
    this.glassThicknessMm = 0.0,
    this.paneWidthCm = 0.0,
    this.paneHeightCm = 0.0,
    this.paneCount = 0,
  }) : requestedQty = requestedQty ?? qty;

  bool get isAluminumProfile =>
      category.trim().toLowerCase() == 'aluminum';

  bool get isGlass => category.trim().toLowerCase() == 'glass';

  double get effectiveQty => isAvailable ? qty : 0.0;

  double get lineTotal => effectiveQty * unitPrice;

  bool get isQuantityModified =>
      isAvailable && (qty - requestedQty).abs() > 0.001;

  OrderLineItem copyWith({
    String? itemId,
    String? nameArabic,
    String? category,
    double? requestedQty,
    double? qty,
    bool? isAvailable,
    String? unit,
    double? unitPrice,
    String? projectId,
    String? projectName,
    String? unitId,
    String? note,
    String? supplierNote,
    String? profileCode,
    String? color,
    double? barLengthCm,
    String? glassType,
    double? glassThicknessMm,
    double? paneWidthCm,
    double? paneHeightCm,
    int? paneCount,
  }) {
    return OrderLineItem(
      itemId: itemId ?? this.itemId,
      nameArabic: nameArabic ?? this.nameArabic,
      category: category ?? this.category,
      requestedQty: requestedQty ?? this.requestedQty,
      qty: qty ?? this.qty,
      isAvailable: isAvailable ?? this.isAvailable,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      projectId: projectId ?? this.projectId,
      projectName: projectName ?? this.projectName,
      unitId: unitId ?? this.unitId,
      note: note ?? this.note,
      supplierNote: supplierNote ?? this.supplierNote,
      profileCode: profileCode ?? this.profileCode,
      color: color ?? this.color,
      barLengthCm: barLengthCm ?? this.barLengthCm,
      glassType: glassType ?? this.glassType,
      glassThicknessMm: glassThicknessMm ?? this.glassThicknessMm,
      paneWidthCm: paneWidthCm ?? this.paneWidthCm,
      paneHeightCm: paneHeightCm ?? this.paneHeightCm,
      paneCount: paneCount ?? this.paneCount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'nameArabic': nameArabic,
      'name': nameArabic,
      'category': category,
      'requestedQty': requestedQty,
      'qty': isAvailable ? qty : 0.0,
      'isAvailable': isAvailable,
      'unit': unit,
      'unitPrice': 0.0, // Orders are strictly price-free (Spec §4)
      'projectId': projectId,
      'projectName': projectName,
      'unitId': unitId,
      'note': note,
      'supplierNote': supplierNote,
      'profileCode': profileCode,
      'color': color,
      'barLengthCm': barLengthCm,
      'glassType': glassType,
      'glassThicknessMm': glassThicknessMm,
      'paneWidthCm': paneWidthCm,
      'paneHeightCm': paneHeightCm,
      'paneCount': paneCount,
    };
  }

  factory OrderLineItem.fromMap(Map<String, dynamic> map) {
    final parsedQty = (map['qty'] as num?)?.toDouble() ?? 1.0;
    final parsedReqQty =
        (map['requestedQty'] as num?)?.toDouble() ?? parsedQty;
    final parsedAvail = map['isAvailable'] as bool? ?? true;

    return OrderLineItem(
      itemId: map['itemId'] as String? ?? '',
      nameArabic:
          map['nameArabic'] as String? ?? (map['name'] as String? ?? ''),
      category: map['category'] as String? ?? 'aluminum',
      requestedQty: parsedReqQty,
      qty: parsedQty,
      isAvailable: parsedAvail,
      unit: map['unit'] as String? ?? 'piece',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
      projectId: map['projectId'] as String? ?? '',
      projectName: map['projectName'] as String? ?? '',
      unitId: map['unitId'] as String? ?? '',
      note: map['note'] as String? ?? '',
      supplierNote: map['supplierNote'] as String? ?? '',
      profileCode: map['profileCode'] as String? ?? '',
      color: map['color'] as String? ?? '',
      barLengthCm: (map['barLengthCm'] as num?)?.toDouble() ?? 0.0,
      glassType: map['glassType'] as String? ?? '',
      glassThicknessMm: (map['glassThicknessMm'] as num?)?.toDouble() ?? 0.0,
      paneWidthCm: (map['paneWidthCm'] as num?)?.toDouble() ?? 0.0,
      paneHeightCm: (map['paneHeightCm'] as num?)?.toDouble() ?? 0.0,
      paneCount: (map['paneCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class OrderStatusHistoryEntry {
  final String status;
  final String changedBy;
  final String changedAt;
  final String note;

  const OrderStatusHistoryEntry({
    required this.status,
    required this.changedBy,
    required this.changedAt,
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'changedBy': changedBy,
      'changedAt': changedAt,
      'note': note,
    };
  }

  factory OrderStatusHistoryEntry.fromMap(Map<String, dynamic> map) {
    return OrderStatusHistoryEntry(
      status: map['status'] as String? ?? '',
      changedBy: map['changedBy'] as String? ?? '',
      changedAt: map['changedAt']?.toString() ?? '',
      note: map['note'] as String? ?? '',
    );
  }
}

class OrderModel {
  final String id;
  final String orderNumber;
  final OrderType orderType;
  final String batchGroupId;
  final String workshopId;
  final String workshopName;
  final String workshopPhone;
  final String workshopLocation;
  final String supplierId;
  final String supplierName;
  final String projectId;
  final String projectName;
  final OrderStatus status;
  final List<OrderLineItem> items;
  final String notes;
  final String supplierResponseNote;
  final String idempotencyKey;
  final double totalAmount;
  final String currency;
  final String pdfUrl;
  final String? confirmedBy;
  final DateTime? confirmedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<OrderStatusHistoryEntry> statusHistory;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    this.orderType = OrderType.aluminum,
    this.batchGroupId = '',
    required this.workshopId,
    this.workshopName = '',
    this.workshopPhone = '',
    this.workshopLocation = '',
    required this.supplierId,
    this.supplierName = '',
    this.projectId = '',
    this.projectName = '',
    this.status = OrderStatus.sent,
    required this.items,
    this.notes = '',
    this.supplierResponseNote = '',
    required this.idempotencyKey,
    this.totalAmount = 0.0,
    this.currency = 'SAR',
    this.pdfUrl = '',
    this.confirmedBy,
    this.confirmedAt,
    this.createdAt,
    this.updatedAt,
    this.statusHistory = const [],
  });

  bool get isConfirmed =>
      status == OrderStatus.confirmed ||
      status == OrderStatus.preparing ||
      status == OrderStatus.completed;

  double get computedTotal =>
      items.fold<double>(0.0, (acc, item) => acc + item.lineTotal);

  int get availableItemsCount =>
      items.where((i) => i.isAvailable && i.qty > 0).length;

  int get unavailableItemsCount =>
      items.where((i) => !i.isAvailable || i.qty <= 0).length;

  static String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  /// Formats a price-free Arabic WhatsApp order message (Spec §3 & §4).
  /// Contains quantities and dimensions ONLY — zero prices.
  String buildWhatsAppMessage({String? pdfDownloadUrl}) {
    final buffer = StringBuffer();
    buffer.writeln(
      '*${orderType.arabicLabel} — ${workshopName.isNotEmpty ? workshopName : "ورشة ألمنيوم"}*',
    );
    buffer.writeln('رقم الطلب: $orderNumber');
    if (projectName.isNotEmpty) {
      buffer.writeln('المشروع: $projectName');
    }
    if (supplierName.isNotEmpty) {
      buffer.writeln('المورد: $supplierName');
    }
    buffer.writeln('-------------------------');

    if (orderType == OrderType.glass) {
      for (final item in items) {
        final typeStr =
            item.glassType.isNotEmpty ? item.glassType : item.nameArabic;
        final thickStr = item.glassThicknessMm > 0
            ? ' | سماكة ${_fmtNum(item.glassThicknessMm)} ملم'
            : '';
        final dimsStr = (item.paneWidthCm > 0 && item.paneHeightCm > 0)
            ? ' | المقاس: ${_fmtNum(item.paneWidthCm)}×${_fmtNum(item.paneHeightCm)} سم'
            : '';
        final countStr = item.paneCount > 0
            ? ' | العدد: ${item.paneCount} لوح'
            : ' | الكمية: ${_fmtNum(item.qty)} ${item.unit}';
        buffer.writeln('• $typeStr$thickStr$dimsStr$countStr');
      }
    } else {
      final profiles = items.where((i) => i.isAluminumProfile).toList();
      final extras = items.where((i) => !i.isAluminumProfile).toList();

      if (profiles.isNotEmpty) {
        buffer.writeln('*بروفيلات الألمنيوم:*');
        for (final item in profiles) {
          final codeStr =
              item.profileCode.isNotEmpty ? '[${item.profileCode}] ' : '';
          final colorStr =
              item.color.isNotEmpty ? ' | اللون: ${item.color}' : '';
          final lenStr = item.barLengthCm > 0
              ? ' | الطول: ${_fmtNum(item.barLengthCm)} سم'
              : '';
          buffer.writeln(
            '• $codeStr${item.nameArabic}$colorStr$lenStr | العدد: ${_fmtNum(item.qty)} بار',
          );
        }
      }
      if (extras.isNotEmpty) {
        if (profiles.isNotEmpty) buffer.writeln('');
        buffer.writeln('*الإكسسوارات والكاوتشوك:*');
        for (final item in extras) {
          final noteSuffix = item.note.isNotEmpty ? ' (${item.note})' : '';
          buffer.writeln(
            '• ${item.nameArabic} — ${_fmtNum(item.qty)} ${item.unit}$noteSuffix',
          );
        }
      }
    }

    buffer.writeln('-------------------------');
    if (notes.isNotEmpty) {
      buffer.writeln('ملاحظات الورشة: $notes');
    }
    if (workshopLocation.isNotEmpty) {
      buffer.writeln('الموقع: $workshopLocation');
    }
    if (workshopPhone.isNotEmpty) {
      buffer.writeln('هاتف الورشة: $workshopPhone');
    }

    final resolvedPdf = (pdfDownloadUrl ?? pdfUrl).trim();
    if (resolvedPdf.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('ملف الطلبية PDF:');
      buffer.writeln(resolvedPdf);
    }

    return buffer.toString().trim();
  }

  Uri buildWhatsAppUri(String rawPhone, {String? pdfDownloadUrl}) {
    final cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final encoded = Uri.encodeComponent(
      buildWhatsAppMessage(pdfDownloadUrl: pdfDownloadUrl),
    );
    return Uri.parse('https://wa.me/$cleanPhone?text=$encoded');
  }

  /// Builds a WhatsApp link for the Supplier to chat directly with the Workshop Owner.
  Uri? buildSupplierToOwnerWhatsAppUri() {
    final cleanPhone = workshopPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.isEmpty) return null;
    final msg = StringBuffer();
    msg.write('السلام عليكم');
    if (workshopName.isNotEmpty) msg.write(' $workshopName');
    msg.write('، بخصوص ${orderType.arabicLabel} رقم $orderNumber');
    if (projectName.isNotEmpty) msg.write(' (مشروع: $projectName)');
    msg.write(' الواردة عبر تطبيق مقياس.');
    return Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(msg.toString())}',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderNumber': orderNumber,
      'orderType': orderType.name,
      'batchGroupId': batchGroupId,
      'workshopId': workshopId,
      'workshopName': workshopName,
      'workshopPhone': workshopPhone,
      'workshopLocation': workshopLocation,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'projectId': projectId,
      'projectName': projectName,
      'status': status.name,
      'items': items.map((i) => i.toMap()).toList(),
      'notes': notes,
      'supplierResponseNote': supplierResponseNote,
      'idempotencyKey': idempotencyKey,
      'totalAmount': 0.0, // Price-free orders (Spec §4)
      'currency': currency,
      'pdfUrl': pdfUrl,
      'statusHistory': statusHistory.map((h) => h.toMap()).toList(),
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    final rawItems = map['items'];
    final itemsList = rawItems is Iterable
        ? rawItems
            .whereType<Map>()
            .map((m) => OrderLineItem.fromMap(Map<String, dynamic>.from(m)))
            .toList()
        : <OrderLineItem>[];

    final rawHistory = map['statusHistory'];
    final historyList = rawHistory is Iterable
        ? rawHistory
            .whereType<Map>()
            .map(
              (m) =>
                  OrderStatusHistoryEntry.fromMap(Map<String, dynamic>.from(m)),
            )
            .toList()
        : <OrderStatusHistoryEntry>[];

    final firstProjId = itemsList.isNotEmpty ? itemsList.first.projectId : '';
    final firstProjName =
        itemsList.isNotEmpty ? itemsList.first.projectName : '';

    final explicitType = map['orderType'] as String?;
    final inferredType = explicitType != null
        ? OrderType.fromString(explicitType)
        : (itemsList.isNotEmpty && itemsList.every((i) => i.isGlass)
            ? OrderType.glass
            : OrderType.aluminum);

    return OrderModel(
      id: docId ?? (map['id'] as String? ?? ''),
      orderNumber: map['orderNumber'] as String? ?? 'PO-0000',
      orderType: inferredType,
      batchGroupId: map['batchGroupId'] as String? ?? '',
      workshopId: map['workshopId'] as String? ?? '',
      workshopName: map['workshopName'] as String? ?? '',
      workshopPhone: map['workshopPhone'] as String? ?? '',
      workshopLocation: map['workshopLocation'] as String? ?? '',
      supplierId: map['supplierId'] as String? ?? '',
      supplierName: map['supplierName'] as String? ?? '',
      projectId: map['projectId'] as String? ?? firstProjId,
      projectName: map['projectName'] as String? ?? firstProjName,
      status: OrderStatus.fromString(map['status'] as String?),
      items: itemsList,
      notes: map['notes'] as String? ?? '',
      supplierResponseNote: map['supplierResponseNote'] as String? ?? '',
      idempotencyKey: map['idempotencyKey'] as String? ?? '',
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      currency: map['currency'] as String? ?? 'SAR',
      pdfUrl: map['pdfUrl'] as String? ?? '',
      confirmedBy: map['confirmedBy'] as String?,
      confirmedAt: parseDate(map['confirmedAt']),
      createdAt: parseDate(map['createdAt']),
      updatedAt: parseDate(map['updatedAt']),
      statusHistory: historyList,
    );
  }
}
