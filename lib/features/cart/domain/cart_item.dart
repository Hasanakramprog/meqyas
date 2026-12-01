import 'package:cloud_firestore/cloud_firestore.dart';

class CartItem {
  final String id;
  final String itemId;
  final String engineItemCode;
  final String nameArabic;
  final double qty;
  final String unit;
  final double unitPrice;
  final String category;
  final String sourceProjectId;
  final String sourceProjectName;
  final String sourceUnitId;
  final String note;
  final String suggestedSupplierId;
  final String profileCode;
  final String color;
  final double barLengthCm;
  final String glassType;
  final double glassThicknessMm;
  final double paneWidthCm;
  final double paneHeightCm;
  final int paneCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CartItem({
    required this.id,
    required this.itemId,
    this.engineItemCode = '',
    required this.nameArabic,
    required this.qty,
    required this.unit,
    this.unitPrice = 0.0,
    this.category = 'aluminum',
    this.sourceProjectId = '',
    this.sourceProjectName = '',
    this.sourceUnitId = '',
    this.note = '',
    this.suggestedSupplierId = '',
    this.profileCode = '',
    this.color = '',
    this.barLengthCm = 0.0,
    this.glassType = '',
    this.glassThicknessMm = 0.0,
    this.paneWidthCm = 0.0,
    this.paneHeightCm = 0.0,
    this.paneCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  bool get isGlassCategory => category.trim().toLowerCase() == 'glass';

  CartItem copyWith({
    String? id,
    String? itemId,
    String? engineItemCode,
    String? nameArabic,
    double? qty,
    String? unit,
    double? unitPrice,
    String? category,
    String? sourceProjectId,
    String? sourceProjectName,
    String? sourceUnitId,
    String? note,
    String? suggestedSupplierId,
    String? profileCode,
    String? color,
    double? barLengthCm,
    String? glassType,
    double? glassThicknessMm,
    double? paneWidthCm,
    double? paneHeightCm,
    int? paneCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CartItem(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      engineItemCode: engineItemCode ?? this.engineItemCode,
      nameArabic: nameArabic ?? this.nameArabic,
      qty: qty ?? this.qty,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
      category: category ?? this.category,
      sourceProjectId: sourceProjectId ?? this.sourceProjectId,
      sourceProjectName: sourceProjectName ?? this.sourceProjectName,
      sourceUnitId: sourceUnitId ?? this.sourceUnitId,
      note: note ?? this.note,
      suggestedSupplierId: suggestedSupplierId ?? this.suggestedSupplierId,
      profileCode: profileCode ?? this.profileCode,
      color: color ?? this.color,
      barLengthCm: barLengthCm ?? this.barLengthCm,
      glassType: glassType ?? this.glassType,
      glassThicknessMm: glassThicknessMm ?? this.glassThicknessMm,
      paneWidthCm: paneWidthCm ?? this.paneWidthCm,
      paneHeightCm: paneHeightCm ?? this.paneHeightCm,
      paneCount: paneCount ?? this.paneCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'engineItemCode': engineItemCode,
      'nameArabic': nameArabic,
      'qty': qty,
      'unit': unit,
      'unitPrice': unitPrice,
      'category': category,
      'sourceProjectId': sourceProjectId,
      'sourceProjectName': sourceProjectName,
      'sourceUnitId': sourceUnitId,
      'note': note,
      'suggestedSupplierId': suggestedSupplierId,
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

  factory CartItem.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    return CartItem(
      id: docId ?? (map['id'] as String? ?? ''),
      itemId: map['itemId'] as String? ?? '',
      engineItemCode: map['engineItemCode'] as String? ?? '',
      nameArabic: map['nameArabic'] as String? ?? '',
      qty: (map['qty'] as num?)?.toDouble() ?? 1.0,
      unit: map['unit'] as String? ?? 'piece',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0.0,
      category: map['category'] as String? ?? 'aluminum',
      sourceProjectId: map['sourceProjectId'] as String? ?? '',
      sourceProjectName: map['sourceProjectName'] as String? ?? '',
      sourceUnitId: map['sourceUnitId'] as String? ?? '',
      note: map['note'] as String? ?? '',
      suggestedSupplierId: map['suggestedSupplierId'] as String? ?? '',
      profileCode: map['profileCode'] as String? ?? '',
      color: map['color'] as String? ?? '',
      barLengthCm: (map['barLengthCm'] as num?)?.toDouble() ?? 0.0,
      glassType: map['glassType'] as String? ?? '',
      glassThicknessMm: (map['glassThicknessMm'] as num?)?.toDouble() ?? 0.0,
      paneWidthCm: (map['paneWidthCm'] as num?)?.toDouble() ?? 0.0,
      paneHeightCm: (map['paneHeightCm'] as num?)?.toDouble() ?? 0.0,
      paneCount: (map['paneCount'] as num?)?.toInt() ?? 0,
      createdAt: parseDate(map['createdAt']),
      updatedAt: parseDate(map['updatedAt']),
    );
  }
}
