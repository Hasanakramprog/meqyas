import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_config.dart';
import '../domain/supplier.dart';

class SuppliersRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  SuppliersRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions = functions ?? FirebaseFunctions.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('suppliers');

  /// Streams ALL suppliers (pending, active, suspended) from Firestore for Admin management.
  Stream<List<Supplier>> watchSuppliers() {
    return _col.snapshots().map((snap) {
      if (snap.docs.isEmpty) {
        return const <Supplier>[];
      }
      final list = snap.docs
          .map((doc) => Supplier.fromMap(doc.data(), docId: doc.id))
          .toList();
      list.sort((a, b) {
        final statusOrder = _statusSortRank(a.status).compareTo(
          _statusSortRank(b.status),
        );
        if (statusOrder != 0) return statusOrder;
        return a.name.compareTo(b.name);
      });
      return list;
    });
  }

  /// Streams ONLY active/approved suppliers for workshop owners.
  Stream<List<Supplier>> watchActiveSuppliers() {
    return watchSuppliers().map(
      (list) => list.where((s) => s.status == SupplierStatus.active).toList(),
    );
  }

  static int _statusSortRank(SupplierStatus status) {
    switch (status) {
      case SupplierStatus.pending:
        return 0;
      case SupplierStatus.active:
        return 1;
      case SupplierStatus.suspended:
        return 2;
    }
  }

  Stream<Supplier?> watchSupplierById(String supplierId) {
    if (supplierId.isEmpty) return Stream.value(null);
    return _col.doc(supplierId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return Supplier.fromMap(doc.data()!, docId: doc.id);
    });
  }

  /// Creates an active supplier with a Firebase Auth account (Admin flow).
  Future<String> createSupplierAccount({
    required String email,
    required String password,
    required String name,
    required String phone,
    required List<String> whatsappPhones,
    required String address,
    SupplierType type = SupplierType.comprehensive,
    double? latitude,
    double? longitude,
  }) async {
    final cleanedWa = whatsappPhones
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList();
    final primaryPhone =
        phone.trim().isNotEmpty ? phone.trim() : (cleanedWa.isNotEmpty ? cleanedWa.first : '');

    try {
      final callable = _functions.httpsCallable('createSupplierUser');
      final res = await callable.call({
        'email': email.trim(),
        'password': password,
        'name': name.trim(),
        'phone': primaryPhone,
        'whatsappPhones': cleanedWa,
        'address': address.trim(),
        'region': address.trim(),
        'type': type.name,
        'status': SupplierStatus.active.name,
        'latitude': ?latitude,
        'longitude': ?longitude,
      });
      return res.data['supplierId'] as String;
    } catch (_) {
      // Spark Plan fallback: create supplier Auth user via secondary FirebaseApp
      // so the currently logged-in Admin session is not interrupted.
      FirebaseApp? secondaryApp;
      try {
        secondaryApp = await Firebase.initializeApp(
          name:
              'SecondarySupplierProvisionApp_${DateTime.now().millisecondsSinceEpoch}',
          options: FirebaseConfig.currentPlatformOptions,
        );
        final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
        final cred = await secondaryAuth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final uid = cred.user!.uid;
        await cred.user!.updateDisplayName(name.trim());

        final supplierRef = _col.doc();
        final now = FieldValue.serverTimestamp();
        final batch = _firestore.batch();
        batch.set(supplierRef, {
          'id': supplierRef.id,
          'ownerUid': uid,
          'email': email.trim(),
          'name': name.trim(),
          'phone': primaryPhone,
          'whatsappPhones': cleanedWa,
          'address': address.trim(),
          'region': address.trim(),
          'latitude': latitude,
          'longitude': longitude,
          'type': type.name,
          'status': SupplierStatus.active.name,
          'createdAt': now,
          'updatedAt': now,
        });
        batch.set(_firestore.collection('users').doc(uid), {
          'uid': uid,
          'email': email.trim(),
          'fullName': name.trim(),
          'phone': primaryPhone,
          'isEmailVerified': true,
          'role': 'supplier',
          'status': 'active',
          'supplierId': supplierRef.id,
          'createdAt': now,
          'updatedAt': now,
        });
        await batch.commit();
        await secondaryAuth.signOut();
        return supplierRef.id;
      } finally {
        await secondaryApp?.delete();
      }
    }
  }

  /// Saves or updates a supplier document directly (Admin or own Supplier).
  Future<String> saveSupplier(Supplier supplier) async {
    final docRef = supplier.id.isNotEmpty ? _col.doc(supplier.id) : _col.doc();
    final now = FieldValue.serverTimestamp();
    final data = supplier.toMap();
    data['updatedAt'] = now;
    if (supplier.id.isEmpty) {
      data['createdAt'] = now;
    }
    await docRef.set(data, SetOptions(merge: true));
    return docRef.id;
  }

  /// Admin approves a pending supplier account.
  Future<void> approveSupplier(Supplier supplier) async {
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();
    batch.set(
      _col.doc(supplier.id),
      {
        ...supplier.copyWith(status: SupplierStatus.active).toMap(),
        'updatedAt': now,
      },
      SetOptions(merge: true),
    );
    if (supplier.ownerUid.trim().isNotEmpty) {
      batch.set(
        _firestore.collection('users').doc(supplier.ownerUid),
        {
          'status': 'active',
          'isEmailVerified': true,
          'updatedAt': now,
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  /// Admin temporarily suspends a supplier (hides from workshops and blocks login).
  Future<void> suspendSupplier(Supplier supplier) async {
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();
    batch.set(
      _col.doc(supplier.id),
      {
        ...supplier.copyWith(status: SupplierStatus.suspended).toMap(),
        'updatedAt': now,
      },
      SetOptions(merge: true),
    );
    if (supplier.ownerUid.trim().isNotEmpty) {
      batch.set(
        _firestore.collection('users').doc(supplier.ownerUid),
        {'status': 'disabled', 'updatedAt': now},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  /// Admin reactivates a suspended supplier.
  Future<void> reactivateSupplier(Supplier supplier) async {
    await approveSupplier(supplier);
  }

  /// Admin changes the supplier's type (comprehensive / aluminum / glass).
  Future<void> changeSupplierType(
    Supplier supplier,
    SupplierType newType,
  ) async {
    await _col.doc(supplier.id).set(
      {
        ...supplier.copyWith(type: newType).toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  /// Admin permanently deletes the supplier document, linked user document(s) in
  /// `users`, and all orders assigned to this supplier in `orders`.
  Future<void> deleteSupplier(Supplier supplier) async {
    final refsToDelete = <DocumentReference<Map<String, dynamic>>>[
      _col.doc(supplier.id),
    ];

    final userIdsToDelete = <String>{
      if (supplier.ownerUid.trim().isNotEmpty) supplier.ownerUid.trim(),
    };

    // Also find any user docs linked via supplierId (handles legacy suppliers without ownerUid)
    final linkedUsers = await _firestore
        .collection('users')
        .where('supplierId', isEqualTo: supplier.id)
        .get();
    for (final doc in linkedUsers.docs) {
      userIdsToDelete.add(doc.id);
    }
    for (final uid in userIdsToDelete) {
      refsToDelete.add(_firestore.collection('users').doc(uid));
    }

    // Find all orders belonging to this supplier
    final supplierOrders = await _firestore
        .collection('orders')
        .where('supplierId', isEqualTo: supplier.id)
        .get();
    for (final doc in supplierOrders.docs) {
      refsToDelete.add(doc.reference);
    }

    // Commit deletes in chunks of 450 (Firestore WriteBatch limit is 500)
    const chunkSize = 450;
    for (var i = 0; i < refsToDelete.length; i += chunkSize) {
      final batch = _firestore.batch();
      final end = (i + chunkSize < refsToDelete.length)
          ? i + chunkSize
          : refsToDelete.length;
      for (var j = i; j < end; j++) {
        batch.delete(refsToDelete[j]);
      }
      await batch.commit();
    }
  }
}

final suppliersRepositoryProvider = Provider<SuppliersRepository>((ref) {
  return SuppliersRepository();
});

/// All suppliers (including pending & suspended) — for Admin screens.
final suppliersListProvider = StreamProvider.autoDispose<List<Supplier>>((ref) {
  final repo = ref.watch(suppliersRepositoryProvider);
  return repo.watchSuppliers();
});

/// Only active/approved suppliers — for Workshop Owners (Cart & Directory).
final activeSuppliersListProvider =
    StreamProvider.autoDispose<List<Supplier>>((ref) {
  final repo = ref.watch(suppliersRepositoryProvider);
  return repo.watchActiveSuppliers();
});

/// Active suppliers eligible for Aluminum orders (aluminum + comprehensive).
final aluminumSuppliersProvider = Provider.autoDispose<List<Supplier>>((ref) {
  final active = ref.watch(activeSuppliersListProvider).value ?? const [];
  return active.where((s) => s.type.suppliesAluminum).toList();
});

/// Active suppliers eligible for Glass orders (glass + comprehensive).
final glassSuppliersProvider = Provider.autoDispose<List<Supplier>>((ref) {
  final active = ref.watch(activeSuppliersListProvider).value ?? const [];
  return active.where((s) => s.type.suppliesGlass).toList();
});

final supplierByIdProvider = StreamProvider.autoDispose
    .family<Supplier?, String>((ref, supplierId) {
      final repo = ref.watch(suppliersRepositoryProvider);
      return repo.watchSupplierById(supplierId);
    });
