import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/item_type_model.dart';

class ProfileSystemInfo {
  final String id;
  final String nameArabic;
  final bool active;

  const ProfileSystemInfo({
    required this.id,
    required this.nameArabic,
    this.active = true,
  });

  factory ProfileSystemInfo.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    return ProfileSystemInfo(
      id: id,
      nameArabic: (map['nameArabic'] as String?)?.trim().isNotEmpty == true
          ? (map['nameArabic'] as String).trim()
          : id,
      active: map['active'] as bool? ?? true,
    );
  }
}

class ItemTypesRepository {
  final FirebaseFirestore _firestore;

  ItemTypesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('itemTypes');

  CollectionReference<Map<String, dynamic>> get _profileSystemsCollection =>
      _firestore.collection('profileSystems');

  static List<ItemTypeModel> _mergeWithDefaults(List<ItemTypeModel> remote) {
    final byCode = <String, ItemTypeModel>{};
    for (final d in ItemTypeModel.defaults) {
      byCode[d.code] = d;
    }
    for (final item in remote) {
      byCode[item.code] = item;
    }
    final list = byCode.values.toList()
      ..sort((a, b) {
        final orderDiff = a.sortOrder.compareTo(b.sortOrder);
        if (orderDiff != 0) return orderDiff;
        return a.nameArabic.compareTo(b.nameArabic);
      });
    return list;
  }

  /// Streams all item types (active + hidden) for Admin management.
  Stream<List<ItemTypeModel>> watchAllItemTypes() {
    return _collection.snapshots().map((snap) {
      final docs = snap.docs
          .map((d) => ItemTypeModel.fromMap(d.data(), id: d.id))
          .toList();
      return _mergeWithDefaults(docs);
    });
  }

  /// Streams only active item types for Owner unit creation dropdowns.
  Stream<List<ItemTypeModel>> watchActiveItemTypes() {
    return watchAllItemTypes().map(
      (all) => all.where((t) => t.isActive).toList(),
    );
  }

  /// Creates or updates an item type (Admin only via Firestore security rules).
  Future<void> saveItemType(ItemTypeModel itemType) async {
    final docId = itemType.id.isNotEmpty ? itemType.id : itemType.code;
    await _collection.doc(docId).set({
      ...itemType.copyWith(id: docId).toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Toggles status between `active` and `hidden` (never deletes so old projects stay valid).
  /// Writes the full normalized document so Firestore schema validation passes even on first write.
  Future<void> setStatus(ItemTypeModel itemType, String status) async {
    await saveItemType(itemType.copyWith(status: status));
  }

  /// Streams active profile systems from top-level `profileSystems` collection.
  Stream<List<ProfileSystemInfo>> watchProfileSystems() {
    return _profileSystemsCollection.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => ProfileSystemInfo.fromMap(d.data(), id: d.id))
          .where((p) => p.active)
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      return list;
    });
  }

  /// Creates or updates a profile system document in `profileSystems/{id}` (Admin only).
  Future<void> ensureProfileSystem({
    required String id,
    String? nameArabic,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty || cleanId == '*') return;
    final ref = _profileSystemsCollection.doc(cleanId);
    final snap = await ref.get();
    await ref.set({
      'id': cleanId,
      'nameArabic': (nameArabic != null && nameArabic.trim().isNotEmpty)
          ? nameArabic.trim()
          : (snap.data()?['nameArabic'] ?? cleanId),
      'active': true,
      if (!snap.exists) 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Seeds default `window` and `facade` documents if missing.
  Future<void> seedDefaultsIfMissing() async {
    final batch = _firestore.batch();
    for (final item in ItemTypeModel.defaults) {
      final ref = _collection.doc(item.id);
      batch.set(ref, {
        ...item.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }
}

final itemTypesRepositoryProvider = Provider<ItemTypesRepository>((ref) {
  return ItemTypesRepository();
});

/// All item types (active + hidden) for Admin screens.
final allItemTypesProvider = StreamProvider<List<ItemTypeModel>>((ref) {
  return ref.watch(itemTypesRepositoryProvider).watchAllItemTypes();
});

/// Active item types only for Owner dropdowns and editors.
final activeItemTypesProvider = StreamProvider<List<ItemTypeModel>>((ref) {
  return ref.watch(itemTypesRepositoryProvider).watchActiveItemTypes();
});

/// Active profile systems from Firestore `profileSystems` collection.
final profileSystemsProvider = StreamProvider<List<ProfileSystemInfo>>((ref) {
  return ref.watch(itemTypesRepositoryProvider).watchProfileSystems();
});
