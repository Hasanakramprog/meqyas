import 'package:flutter/material.dart';

/// Admin-managed Item Type definition (e.g., شباك، واجهة، باب مفصلي، باب سحاب).
/// Stored in Firestore `itemTypes/{itemTypeId}`.
class ItemTypeModel {
  final String id;
  final String code;
  final String nameArabic;
  final String icon;
  final String status; // 'active' | 'hidden'
  final int sortOrder;
  final List<String> visibleFields;
  final List<String> allowedProfileSystemIds; // empty = all profile systems

  const ItemTypeModel({
    required this.id,
    required this.code,
    required this.nameArabic,
    this.icon = 'window',
    this.status = 'active',
    this.sortOrder = 0,
    this.visibleFields = defaultVisibleFields,
    this.allowedProfileSystemIds = const [],
  });

  static const List<String> defaultVisibleFields = [
    'sashCount',
    'hasScreen',
    'glazingMode',
    'sharhOption',
  ];

  static const List<String> allAvailableFields = [
    'sashCount',
    'hasScreen',
    'glazingMode',
    'sharhOption',
    'rollerType',
    'meshType',
    'puttyQtyPerUnit',
  ];

  static const Map<String, String> fieldLabelsArabic = {
    'sashCount': 'عدد الدرف',
    'hasScreen': 'شبك / منخل',
    'glazingMode': 'نوع الزجاج (مفرد/دبل)',
    'sharhOption': 'خيار الشرح',
    'rollerType': 'نوع العجل / الدولاب',
    'meshType': 'نوع الشبك (فايبر/ألمنيوم)',
    'puttyQtyPerUnit': 'كمية المعجونة',
  };

  static const Map<String, IconData> availableIcons = {
    'window': Icons.window_rounded,
    'facade': Icons.view_column_rounded,
    'door': Icons.door_front_door_outlined,
    'sliding_door': Icons.door_sliding_outlined,
    'partition': Icons.view_quilt_outlined,
    'balcony': Icons.balcony_rounded,
    'curtain_wall': Icons.grid_view_rounded,
    'shutter': Icons.blinds_rounded,
    'custom': Icons.architecture_rounded,
  };

  static const Map<String, String> iconLabelsArabic = {
    'window': 'شباك',
    'facade': 'واجهة',
    'door': 'باب مفصلي',
    'sliding_door': 'باب سحاب',
    'partition': 'قاطع زجاجي',
    'balcony': 'درابزين / بلكونة',
    'curtain_wall': 'واجهة كيرتن وول',
    'shutter': 'أباجور / شتر',
    'custom': 'عنصر هندسي عام',
  };

  /// Built-in defaults so existing projects and offline sessions always have
  /// `window` and `facade` even before Admin seeds Firestore.
  static const List<ItemTypeModel> defaults = [
    ItemTypeModel(
      id: 'window',
      code: 'window',
      nameArabic: 'شباك',
      icon: 'window',
      status: 'active',
      sortOrder: 1,
      visibleFields: defaultVisibleFields,
    ),
    ItemTypeModel(
      id: 'facade',
      code: 'facade',
      nameArabic: 'واجهة',
      icon: 'facade',
      status: 'active',
      sortOrder: 2,
      visibleFields: defaultVisibleFields,
    ),
  ];

  bool get isActive => status == 'active';
  bool get isHidden => status == 'hidden';
  bool get supportsAllProfileSystems => allowedProfileSystemIds.isEmpty;

  IconData get iconData => availableIcons[icon] ?? Icons.architecture_rounded;

  bool supportsProfileSystem(String profileSystemId) {
    if (allowedProfileSystemIds.isEmpty) return true;
    return allowedProfileSystemIds.contains(profileSystemId);
  }

  ItemTypeModel copyWith({
    String? id,
    String? code,
    String? nameArabic,
    String? icon,
    String? status,
    int? sortOrder,
    List<String>? visibleFields,
    List<String>? allowedProfileSystemIds,
  }) {
    return ItemTypeModel(
      id: id ?? this.id,
      code: code ?? this.code,
      nameArabic: nameArabic ?? this.nameArabic,
      icon: icon ?? this.icon,
      status: status ?? this.status,
      sortOrder: sortOrder ?? this.sortOrder,
      visibleFields: visibleFields ?? this.visibleFields,
      allowedProfileSystemIds:
          allowedProfileSystemIds ?? this.allowedProfileSystemIds,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'nameArabic': nameArabic,
      'icon': icon,
      'status': status,
      'sortOrder': sortOrder,
      'visibleFields': visibleFields,
      'allowedProfileSystemIds': allowedProfileSystemIds,
    };
  }

  factory ItemTypeModel.fromMap(Map<String, dynamic> map, {required String id}) {
    return ItemTypeModel(
      id: id,
      code: (map['code'] as String?)?.trim().isNotEmpty == true
          ? (map['code'] as String).trim()
          : id,
      nameArabic: (map['nameArabic'] as String?)?.trim().isNotEmpty == true
          ? (map['nameArabic'] as String).trim()
          : id,
      icon: map['icon'] as String? ?? 'window',
      status: map['status'] as String? ?? 'active',
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 99,
      visibleFields: (map['visibleFields'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          defaultVisibleFields,
      allowedProfileSystemIds: (map['allowedProfileSystemIds'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}
