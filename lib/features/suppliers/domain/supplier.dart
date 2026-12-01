import 'package:cloud_firestore/cloud_firestore.dart';

enum SupplierType {
  comprehensive,
  aluminum,
  glass;

  String get arabicLabel {
    switch (this) {
      case SupplierType.comprehensive:
        return 'شامل';
      case SupplierType.aluminum:
        return 'ألمنيوم';
      case SupplierType.glass:
        return 'زجاج';
    }
  }

  String get arabicDescription {
    switch (this) {
      case SupplierType.comprehensive:
        return 'يورّد كل شيء (بروفيلات الألمنيوم، الزجاج، الإكسسوارات، الكاوتشوك)';
      case SupplierType.aluminum:
        return 'يورّد بروفيلات الألمنيوم والإكسسوارات والكاوتشوك';
      case SupplierType.glass:
        return 'يورّد الزجاج فقط';
    }
  }

  bool get suppliesAluminum =>
      this == SupplierType.comprehensive || this == SupplierType.aluminum;

  bool get suppliesGlass =>
      this == SupplierType.comprehensive || this == SupplierType.glass;

  static SupplierType fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'aluminum':
        return SupplierType.aluminum;
      case 'glass':
        return SupplierType.glass;
      case 'comprehensive':
      case 'all':
      default:
        return SupplierType.comprehensive;
    }
  }
}

enum SupplierStatus {
  pending,
  active,
  suspended;

  String get arabicLabel {
    switch (this) {
      case SupplierStatus.pending:
        return 'معلّق بانتظار الموافقة';
      case SupplierStatus.active:
        return 'معتمد';
      case SupplierStatus.suspended:
        return 'موقوف مؤقتاً';
    }
  }

  static SupplierStatus fromString(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'pending':
        return SupplierStatus.pending;
      case 'suspended':
      case 'disabled':
        return SupplierStatus.suspended;
      case 'active':
      default:
        return SupplierStatus.active;
    }
  }
}

class Supplier {
  final String id;
  final String name;
  final String phone;
  final List<String> whatsappPhones;
  final String address;
  final String region;
  final double? latitude;
  final double? longitude;
  final SupplierType type;
  final SupplierStatus status;
  final String ownerUid;
  final String email;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Supplier({
    required this.id,
    required this.name,
    this.phone = '',
    this.whatsappPhones = const [],
    this.address = '',
    this.region = '',
    this.latitude,
    this.longitude,
    this.type = SupplierType.comprehensive,
    this.status = SupplierStatus.active,
    this.ownerUid = '',
    this.email = '',
    this.createdAt,
    this.updatedAt,
  });

  bool get isActive => status == SupplierStatus.active;
  bool get isPending => status == SupplierStatus.pending;
  bool get isSuspended => status == SupplierStatus.suspended;

  String get displayRegion =>
      region.trim().isNotEmpty ? region.trim() : address.trim();

  bool get hasGpsLocation => latitude != null && longitude != null;

  Uri? get googleMapsUri => hasGpsLocation
      ? Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
        )
      : null;

  List<String> get allWhatsappNumbers {
    final numbers = <String>[
      ...whatsappPhones.map((p) => p.trim()).where((p) => p.isNotEmpty),
      if (phone.trim().isNotEmpty) phone.trim(),
    ];
    return numbers.toSet().toList();
  }

  Supplier copyWith({
    String? id,
    String? name,
    String? phone,
    List<String>? whatsappPhones,
    String? address,
    String? region,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    SupplierType? type,
    SupplierStatus? status,
    String? ownerUid,
    String? email,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      whatsappPhones: whatsappPhones ?? this.whatsappPhones,
      address: address ?? this.address,
      region: region ?? this.region,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
      type: type ?? this.type,
      status: status ?? this.status,
      ownerUid: ownerUid ?? this.ownerUid,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    final cleanedWa = whatsappPhones
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList();
    final primaryPhone =
        phone.trim().isNotEmpty ? phone.trim() : (cleanedWa.isNotEmpty ? cleanedWa.first : '');
    final effRegion = region.trim().isNotEmpty ? region.trim() : address.trim();

    return {
      'name': name.trim(),
      'phone': primaryPhone,
      'whatsappPhones': cleanedWa,
      'address': effRegion,
      'region': effRegion,
      'latitude': latitude,
      'longitude': longitude,
      'type': type.name,
      'status': status.name,
      if (ownerUid.trim().isNotEmpty) 'ownerUid': ownerUid.trim(),
      if (email.trim().isNotEmpty) 'email': email.trim(),
    };
  }

  factory Supplier.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime? parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      if (val is String) return DateTime.tryParse(val);
      return null;
    }

    final rawWhatsapp = map['whatsappPhones'];
    final whatsappList = rawWhatsapp is Iterable
        ? rawWhatsapp.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList()
        : <String>[];

    final regionVal = (map['region'] as String?)?.trim() ?? '';
    final addressVal = (map['address'] as String?)?.trim() ?? '';

    return Supplier(
      id: docId ?? (map['id'] as String? ?? ''),
      name: map['name'] as String? ?? 'مورد بدون اسم',
      phone: map['phone'] as String? ?? '',
      whatsappPhones: whatsappList,
      address: addressVal.isNotEmpty ? addressVal : regionVal,
      region: regionVal.isNotEmpty ? regionVal : addressVal,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      type: SupplierType.fromString(map['type'] as String?),
      status: SupplierStatus.fromString(map['status'] as String?),
      ownerUid: map['ownerUid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      createdAt: parseDate(map['createdAt']),
      updatedAt: parseDate(map['updatedAt']),
    );
  }
}
