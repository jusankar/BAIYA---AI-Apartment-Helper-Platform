import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/services/translation_service.dart';
import '../../firebase_options.dart';
import '../models/work_order_model.dart';

class BaiyaFirestoreRepository {
  BaiyaFirestoreRepository() {
    _initFirestoreStreams();
  }

  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
      );

  /// Only the bootstrap Admin account (`baiya@admin.com` / `admin123`) is kept so
  /// Admin can sign in on a clean database and create Apartments, Blocks, Doors,
  /// Baiyas, and House Owners. All temporary/hardcoded demo apartments, doors,
  /// users, and work orders have been removed.
  static const AppUserModel bootstrapAdminAccount = AppUserModel(
    uid: 'user_admin_main',
    name: 'BAIYA Platform Admin',
    email: 'baiya@admin.com',
    password: 'admin123',
    role: 'admin',
    preferredLanguage: 'English',
    apartmentId: '',
    apartmentName: '',
    isActive: true,
  );

  static const Set<String> _legacyDemoIds = {
    'apt_doshi_manor',
    'apt_green_valley',
    'user_baiya_doshi_1',
    'user_baiya_1',
    'user_owner_doshi_a2',
    'user_owner_doshi_d3',
    'user_owner_g2',
  };

  static bool _isLegacyDemoDocId(String id) {
    if (_legacyDemoIds.contains(id)) return true;
    if (id.startsWith('house_dm_') ||
        id.startsWith('house_gv_') ||
        id.startsWith('wo_dm_') ||
        id.startsWith('wo_gv_') ||
        id.startsWith('wo_done_')) {
      return true;
    }
    return false;
  }

  List<ApartmentModel> _apartments = [];
  List<HouseUnitModel> _houses = [];
  List<WorkOrderModel> _workOrders = [];
  List<AppUserModel> _accounts = [bootstrapAdminAccount];

  final StreamController<List<ApartmentModel>> _apartmentsCtrl =
      StreamController<List<ApartmentModel>>.broadcast();
  final StreamController<List<HouseUnitModel>> _housesCtrl =
      StreamController<List<HouseUnitModel>>.broadcast();
  final StreamController<List<WorkOrderModel>> _ordersCtrl =
      StreamController<List<WorkOrderModel>>.broadcast();
  final StreamController<List<AppUserModel>> _accountsCtrl =
      StreamController<List<AppUserModel>>.broadcast();

  StreamSubscription? _aptSub;
  StreamSubscription? _houseSub;
  StreamSubscription? _orderSub;
  StreamSubscription? _userSub;

  Future<void> _initFirestoreStreams() async {
    // 1. Ensure bootstrap Admin exists in Firestore and purge any old demo documents
    try {
      await _db
          .collection('users')
          .doc(bootstrapAdminAccount.uid)
          .set(bootstrapAdminAccount.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Admin bootstrap notice: $e');
    }

    // 2. Listen to Apartments collection from Firestore
    _aptSub = _db.collection('apartments').snapshots().listen(
      (snapshot) async {
        final loaded = <ApartmentModel>[];
        for (final doc in snapshot.docs) {
          if (_isLegacyDemoDocId(doc.id)) {
            try {
              await doc.reference.delete();
            } catch (_) {}
            continue;
          }
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          loaded.add(ApartmentModel.fromMap(data));
        }
        _apartments = loaded;
        _apartmentsCtrl.add(_apartments);
      },
      onError: (e) => debugPrint('Apartments stream error: $e'),
    );

    // 3. Listen to Houses (Blocks & Doors) collection from Firestore
    _houseSub = _db.collection('houses').snapshots().listen(
      (snapshot) async {
        final loaded = <HouseUnitModel>[];
        for (final doc in snapshot.docs) {
          if (_isLegacyDemoDocId(doc.id)) {
            try {
              await doc.reference.delete();
            } catch (_) {}
            continue;
          }
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          loaded.add(HouseUnitModel.fromMap(data));
        }
        _houses = loaded;
        _housesCtrl.add(_houses);
      },
      onError: (e) => debugPrint('Houses stream error: $e'),
    );

    // 4. Listen to Work Orders collection from Firestore
    _orderSub = _db.collection('work_orders').snapshots().listen(
      (snapshot) async {
        final loaded = <WorkOrderModel>[];
        for (final doc in snapshot.docs) {
          if (_isLegacyDemoDocId(doc.id)) {
            try {
              await doc.reference.delete();
            } catch (_) {}
            continue;
          }
          final data = Map<String, dynamic>.from(doc.data());
          data['id'] = doc.id;
          loaded.add(WorkOrderModel.fromMap(data));
        }
        _workOrders = loaded;
        _ordersCtrl.add(_workOrders);
      },
      onError: (e) => debugPrint('WorkOrders stream error: $e'),
    );

    // 5. Listen to Users collection from Firestore
    _userSub = _db.collection('users').snapshots().listen(
      (snapshot) async {
        final loaded = <AppUserModel>[];
        bool hasAdmin = false;
        for (final doc in snapshot.docs) {
          if (_isLegacyDemoDocId(doc.id)) {
            try {
              await doc.reference.delete();
            } catch (_) {}
            continue;
          }
          final data = Map<String, dynamic>.from(doc.data());
          data['uid'] = doc.id;
          final user = AppUserModel.fromMap(data);
          if (user.email.toLowerCase() ==
              bootstrapAdminAccount.email.toLowerCase()) {
            hasAdmin = true;
          }
          loaded.add(user);
        }
        if (!hasAdmin) {
          loaded.insert(0, bootstrapAdminAccount);
        }
        _accounts = loaded;
        _accountsCtrl.add(_accounts);
      },
      onError: (e) => debugPrint('Users stream error: $e'),
    );
  }

  void dispose() {
    _aptSub?.cancel();
    _houseSub?.cancel();
    _orderSub?.cancel();
    _userSub?.cancel();
  }

  List<ApartmentModel> get apartments => List.unmodifiable(_apartments);
  List<AppUserModel> get accounts => List.unmodifiable(_accounts);
  List<HouseUnitModel> get currentHouses => List.unmodifiable(_houses);
  List<WorkOrderModel> get currentWorkOrders => List.unmodifiable(_workOrders);

  Stream<List<ApartmentModel>> watchApartments() async* {
    yield _apartments;
    yield* _apartmentsCtrl.stream;
  }

  Stream<List<AppUserModel>> watchAccounts() async* {
    yield _accounts;
    yield* _accountsCtrl.stream;
  }

  Stream<List<HouseUnitModel>> watchApartmentHouses(String apartmentId) async* {
    yield getHousesForApartment(apartmentId);
    yield* _housesCtrl.stream.map((_) => getHousesForApartment(apartmentId));
  }

  Stream<List<HouseUnitModel>> watchAllHouses() async* {
    yield _houses;
    yield* _housesCtrl.stream;
  }

  Stream<List<WorkOrderModel>> watchWorkOrders() async* {
    yield _workOrders;
    yield* _ordersCtrl.stream;
  }

  ApartmentModel? getApartmentById(String apartmentId, {String? apartmentName}) {
    if (apartmentId.isNotEmpty) {
      for (final a in _apartments) {
        if (a.id == apartmentId) return a;
      }
    }
    if (apartmentName != null && apartmentName.trim().isNotEmpty) {
      final targetName = apartmentName.trim().toLowerCase();
      for (final a in _apartments) {
        if (a.name.trim().toLowerCase() == targetName) return a;
      }
    }
    return _apartments.isNotEmpty ? _apartments.first : null;
  }

  /// Resilient apartment matcher across Admin, Owner, and Baiya apps:
  /// Matches by exact apartmentId, OR by case-insensitive apartmentName,
  /// OR when only a single apartment exists in the database.
  bool matchesApartment({
    required String itemApartmentId,
    String itemApartmentName = '',
    String? userApartmentId,
    String? userApartmentName,
  }) {
    final cleanUserAptId = (userApartmentId ?? '').trim();
    final cleanUserAptName = (userApartmentName ?? '').trim().toLowerCase();
    final cleanItemAptId = itemApartmentId.trim();
    final cleanItemAptName = itemApartmentName.trim().toLowerCase();

    if (cleanUserAptId.isEmpty && cleanUserAptName.isEmpty) {
      return true;
    }
    if (cleanUserAptId.isNotEmpty && cleanItemAptId == cleanUserAptId) {
      return true;
    }
    if (cleanUserAptName.isNotEmpty &&
        cleanItemAptName.isNotEmpty &&
        cleanItemAptName == cleanUserAptName) {
      return true;
    }
    // Resolve via live apartments collection if an apartment was recreated with the same name
    final resolvedUserApt = getApartmentById(
      cleanUserAptId,
      apartmentName: userApartmentName,
    );
    if (resolvedUserApt != null) {
      if (cleanItemAptId == resolvedUserApt.id) return true;
      if (cleanItemAptName.isNotEmpty &&
          cleanItemAptName == resolvedUserApt.name.trim().toLowerCase()) {
        return true;
      }
    }
    if (_apartments.length == 1) {
      return true;
    }
    return false;
  }

  List<HouseUnitModel> getHousesForApartment(
    String apartmentId, {
    String? apartmentName,
  }) {
    if (apartmentId.isEmpty && (apartmentName == null || apartmentName.isEmpty)) {
      if (_apartments.length == 1) {
        return getHousesForApartment(_apartments.first.id);
      }
      return List.from(_houses);
    }
    final list = _houses
        .where((h) => matchesApartment(
              itemApartmentId: h.apartmentId,
              itemApartmentName: h.apartmentName,
              userApartmentId: apartmentId,
              userApartmentName: apartmentName,
            ))
        .toList();
    list.sort((a, b) {
      final blockCmp = a.floorOrder.compareTo(b.floorOrder);
      if (blockCmp != 0) return blockCmp;
      return a.doorNumber.compareTo(b.doorNumber);
    });
    return list;
  }

  List<String> getBlocksForApartment(String apartmentId) {
    final houses = getHousesForApartment(apartmentId);
    final blocks = <String>[];
    for (final h in houses) {
      if (!blocks.contains(h.floorName)) {
        blocks.add(h.floorName);
      }
    }
    return blocks;
  }

  List<HouseUnitModel> getDoorsForBlock(String apartmentId, String blockName) {
    return getHousesForApartment(apartmentId)
        .where((h) => h.floorName == blockName)
        .toList();
  }

  /// Wipes all Apartments, Houses, Work Orders, Settlements, Bills, and non-Admin Users from Firestore
  Future<void> clearAllDatabaseData() async {
    final collectionsToClear = [
      'apartments',
      'houses',
      'work_orders',
      'work_order_history',
      'baiya_settlements',
      'owner_bills',
      'notifications',
    ];
    for (final col in collectionsToClear) {
      try {
        final snap = await _db.collection(col).get();
        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      } catch (e) {
        debugPrint('Clear collection $col notice: $e');
      }
    }
    try {
      final userSnap = await _db.collection('users').get();
      for (final doc in userSnap.docs) {
        if (doc.id != bootstrapAdminAccount.uid) {
          await doc.reference.delete();
        }
      }
      await _db
          .collection('users')
          .doc(bootstrapAdminAccount.uid)
          .set(bootstrapAdminAccount.toMap(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('Clear users notice: $e');
    }

    _apartments = [];
    _houses = [];
    _workOrders = [];
    _accounts = [bootstrapAdminAccount];
    _apartmentsCtrl.add(_apartments);
    _housesCtrl.add(_houses);
    _ordersCtrl.add(_workOrders);
    _accountsCtrl.add(_accounts);
  }

  /// Create a new Apartment in Firestore
  Future<ApartmentModel> addApartment({
    required String name,
    String address = '',
  }) async {
    final cleanName = name.trim();
    final slug = cleanName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final id = 'apt_${slug}_${DateTime.now().millisecondsSinceEpoch}';

    final newApt = ApartmentModel(
      id: id,
      name: cleanName,
      address: address.trim(),
      isActive: true,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );

    _apartments = [..._apartments, newApt];
    _apartmentsCtrl.add(_apartments);

    await _db.collection('apartments').doc(newApt.id).set(newApt.toMap());
    return newApt;
  }

  /// Delete an Apartment and its associated Blocks/Doors from Firestore
  Future<void> deleteApartment(String apartmentId) async {
    _apartments = _apartments.where((a) => a.id != apartmentId).toList();
    _apartmentsCtrl.add(_apartments);

    final aptHouses =
        _houses.where((h) => h.apartmentId == apartmentId).toList();
    _houses = _houses.where((h) => h.apartmentId != apartmentId).toList();
    _housesCtrl.add(_houses);

    await _db.collection('apartments').doc(apartmentId).delete();
    for (final h in aptHouses) {
      await _db.collection('houses').doc(h.id).delete();
    }
  }

  /// Configure Block Name & Door Numbers for an Apartment in Firestore
  Future<int> addBlockDoorsToApartment({
    required String apartmentId,
    required String blockName,
    required List<String> doorNumbers,
    String? defaultOwnerName,
  }) async {
    final apt = getApartmentById(apartmentId);
    final aptName = apt?.name ?? '';
    final cleanBlock = blockName.trim();
    if (apartmentId.isEmpty || cleanBlock.isEmpty || doorNumbers.isEmpty) {
      return 0;
    }

    final existingAptHouses = getHousesForApartment(apartmentId);
    int blockOrder = 0;
    final existingBlockHouse = existingAptHouses
        .where((h) => h.floorName.toLowerCase() == cleanBlock.toLowerCase())
        .toList();
    if (existingBlockHouse.isNotEmpty) {
      blockOrder = existingBlockHouse.first.floorOrder;
    } else if (existingAptHouses.isNotEmpty) {
      final maxOrder = existingAptHouses
          .map((h) => h.floorOrder)
          .reduce((a, b) => a > b ? a : b);
      blockOrder = maxOrder + 1;
    }

    int addedCount = 0;
    for (final rawDoor in doorNumbers) {
      final cleanDoor = rawDoor
          .trim()
          .toUpperCase()
          .replaceAll(RegExp(r'[^A-Z0-9\-_]'), '');
      if (cleanDoor.isEmpty) continue;

      final exists = _houses.any(
        (h) =>
            h.apartmentId == apartmentId &&
            h.doorNumber.toUpperCase() == cleanDoor,
      );
      if (exists) continue;

      final houseId = 'house_${apartmentId}_$cleanDoor';
      final newHouse = HouseUnitModel(
        id: houseId,
        apartmentId: apartmentId,
        apartmentName: aptName,
        floorName: cleanBlock,
        floorOrder: blockOrder,
        doorNumber: cleanDoor,
        ownerName: defaultOwnerName?.trim().isNotEmpty == true
            ? defaultOwnerName!.trim()
            : null,
        currentStatus: 'grey',
        pendingRequestsCount: 0,
      );

      _houses = [..._houses, newHouse];
      addedCount++;

      await _db.collection('houses').doc(newHouse.id).set(newHouse.toMap());
    }

    if (addedCount > 0) {
      _housesCtrl.add(_houses);
    }
    return addedCount;
  }

  Future<void> deleteDoorUnit(String houseId) async {
    _houses = _houses.where((h) => h.id != houseId).toList();
    _housesCtrl.add(_houses);
    await _db.collection('houses').doc(houseId).delete();
  }

  Future<void> deleteBlockFromApartment(
    String apartmentId,
    String blockName,
  ) async {
    final toDelete = _houses
        .where((h) => h.apartmentId == apartmentId && h.floorName == blockName)
        .toList();
    _houses = _houses
        .where(
            (h) => !(h.apartmentId == apartmentId && h.floorName == blockName))
        .toList();
    _housesCtrl.add(_houses);

    for (final h in toDelete) {
      await _db.collection('houses').doc(h.id).delete();
    }
  }

  /// Authenticates against Firestore `users` collection (plus bootstrap Admin)
  Future<AppUserModel?> authenticateAsync(
    String email,
    String password,
  ) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();

    if (cleanEmail == bootstrapAdminAccount.email.toLowerCase() &&
        cleanPass == bootstrapAdminAccount.password) {
      return bootstrapAdminAccount;
    }

    // Query Firestore directly so freshly created accounts across devices always work
    try {
      final snap = await _db
          .collection('users')
          .where('email', isEqualTo: cleanEmail)
          .get();
      for (final doc in snap.docs) {
        if (_isLegacyDemoDocId(doc.id)) continue;
        final data = Map<String, dynamic>.from(doc.data());
        data['uid'] = doc.id;
        final user = AppUserModel.fromMap(data);
        if (user.password == cleanPass && user.isActive) {
          return user;
        }
      }
    } catch (e) {
      debugPrint('Firestore auth query notice: $e');
    }

    for (final acc in _accounts) {
      if (acc.email.toLowerCase() == cleanEmail &&
          acc.password == cleanPass &&
          acc.isActive) {
        return acc;
      }
    }
    return null;
  }

  /// Create Baiya or House Owner account against a selected Apartment in Firestore
  Future<AppUserModel> createAccount({
    required String name,
    required String email,
    required String password,
    required String role, // 'baiya' | 'house_owner'
    required String preferredLanguage,
    required String apartmentId,
    String? blockName,
    String? doorNumber,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final apt = getApartmentById(apartmentId);
    final aptName = apt?.name ?? '';
    final existingIdx =
        _accounts.indexWhere((a) => a.email.toLowerCase() == cleanEmail);

    final uid = existingIdx >= 0
        ? _accounts[existingIdx].uid
        : 'user_${role}_${DateTime.now().millisecondsSinceEpoch}';

    String? assignedDoor;
    String? assignedBlock;
    String? assignedHouseId;

    if (role == 'house_owner') {
      assignedDoor = (doorNumber ?? '')
          .trim()
          .toUpperCase()
          .replaceAll(RegExp(r'[^A-Z0-9\-_]'), '');
      final matchingHouse = _houses
          .where((h) =>
              h.apartmentId == apartmentId &&
              h.doorNumber.toUpperCase() == assignedDoor)
          .toList();
      if (matchingHouse.isNotEmpty) {
        assignedHouseId = matchingHouse.first.id;
        assignedBlock = matchingHouse.first.floorName;
      } else if (assignedDoor.isNotEmpty) {
        assignedBlock = (blockName?.trim().isNotEmpty == true)
            ? blockName!.trim()
            : 'Block A';
        await addBlockDoorsToApartment(
          apartmentId: apartmentId,
          blockName: assignedBlock,
          doorNumbers: [assignedDoor],
          defaultOwnerName: name.trim(),
        );
        final createdHouse = getHouseByDoor(
          assignedDoor,
          apartmentId: apartmentId,
        );
        assignedHouseId = createdHouse?.id;
      }
    }

    final newUser = AppUserModel(
      uid: uid,
      name: name.trim(),
      email: cleanEmail,
      password: password.trim(),
      role: role,
      preferredLanguage: preferredLanguage,
      apartmentId: apartmentId,
      apartmentName: aptName,
      blockName: assignedBlock,
      houseId: assignedHouseId,
      doorNumber: assignedDoor,
      isActive: true,
    );

    if (existingIdx >= 0) {
      _accounts[existingIdx] = newUser;
    } else {
      _accounts = [newUser, ..._accounts];
    }
    _accountsCtrl.add(_accounts);

    await _db.collection('users').doc(newUser.uid).set(newUser.toMap());

    if (role == 'house_owner' && assignedDoor != null && assignedDoor.isNotEmpty) {
      for (int i = 0; i < _houses.length; i++) {
        final h = _houses[i];
        if (h.apartmentId == apartmentId &&
            h.doorNumber.toUpperCase() == assignedDoor) {
          final updatedHouse = h.copyWith(ownerName: name.trim());
          _houses[i] = updatedHouse;
          await _db
              .collection('houses')
              .doc(updatedHouse.id)
              .set(updatedHouse.toMap(), SetOptions(merge: true));
        }
      }
      _housesCtrl.add(_houses);
    }

    return newUser;
  }

  Future<void> updateUserLanguage(String uid, String newLanguage) async {
    AppUserModel? updated;
    _accounts = _accounts.map((a) {
      if (a.uid == uid) {
        updated = a.copyWith(preferredLanguage: newLanguage);
        return updated!;
      }
      return a;
    }).toList();
    _accountsCtrl.add(_accounts);

    if (updated != null) {
      await _db
          .collection('users')
          .doc(uid)
          .set(updated!.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> deleteAccount(String uid) async {
    _accounts = _accounts.where((a) => a.uid != uid).toList();
    _accountsCtrl.add(_accounts);
    await _db.collection('users').doc(uid).delete();
  }

  HouseUnitModel? getHouseByDoor(
    String doorNumber, {
    String? apartmentId,
    String? apartmentName,
  }) {
    final cleanDoor = doorNumber.trim().toUpperCase();
    if (cleanDoor.isEmpty) return null;
    if ((apartmentId != null && apartmentId.isNotEmpty) ||
        (apartmentName != null && apartmentName.isNotEmpty)) {
      final match = _houses
          .where((h) =>
              matchesApartment(
                itemApartmentId: h.apartmentId,
                itemApartmentName: h.apartmentName,
                userApartmentId: apartmentId,
                userApartmentName: apartmentName,
              ) &&
              h.doorNumber.toUpperCase() == cleanDoor)
          .toList();
      if (match.isNotEmpty) return match.first;
    }
    final anyMatch = _houses
        .where((h) => h.doorNumber.toUpperCase() == cleanDoor)
        .toList();
    return anyMatch.isNotEmpty ? anyMatch.first : null;
  }

  List<WorkOrderModel> getOrdersForDoor(
    String doorNumber, {
    String? apartmentId,
    String? apartmentName,
  }) {
    final cleanDoor = doorNumber.trim().toUpperCase();
    if (cleanDoor.isEmpty) return [];
    return _workOrders.where((o) {
      final doorMatch = o.doorNumber.toUpperCase() == cleanDoor;
      if ((apartmentId != null && apartmentId.isNotEmpty) ||
          (apartmentName != null && apartmentName.isNotEmpty)) {
        return doorMatch &&
            matchesApartment(
              itemApartmentId: o.apartmentId,
              itemApartmentName: o.apartmentName,
              userApartmentId: apartmentId,
              userApartmentName: apartmentName,
            );
      }
      return doorMatch;
    }).toList();
  }

  /// Looks up a single work order by its unique `order.id`.
  /// Falls back to matching an active order by `doorNumber` only if an order ID was not passed.
  WorkOrderModel? getOrderById(
    String idOrDoor, {
    String? apartmentId,
  }) {
    final clean = idOrDoor.trim();
    if (clean.isEmpty) return null;
    for (final o in _workOrders) {
      if (o.id == clean) return o;
    }
    final activeDoorOrders = getOrdersForDoor(clean, apartmentId: apartmentId)
        .where((o) =>
            o.status != 'completed' &&
            o.status != 'cancelled' &&
            o.status != 'rejected')
        .toList();
    if (activeDoorOrders.isEmpty) return null;
    return activeDoorOrders.first;
  }

  /// Translates `order.originalText` into [targetLanguage] (e.g. Baiya's preferred language)
  /// without adding any extra prefix or metadata, and caches it on the WorkOrder in Firestore.
  Future<String> getTranslatedTextForOrder(
    WorkOrderModel order,
    String targetLanguage,
  ) async {
    final cleanTarget = targetLanguage.trim().isEmpty ? 'Hindi' : targetLanguage.trim();

    if (order.originalLanguage.trim().toLowerCase() ==
        cleanTarget.toLowerCase()) {
      return order.originalText;
    }

    // If already translated into this target language and different from original text, return it
    if (order.targetLanguage.trim().toLowerCase() ==
            cleanTarget.toLowerCase() &&
        order.translatedText.trim().isNotEmpty &&
        order.translatedText.trim() != order.originalText.trim()) {
      return order.translatedText;
    }

    final translated = await TranslationService().translateText(
      text: order.originalText,
      sourceLanguage: order.originalLanguage,
      targetLanguage: cleanTarget,
    );

    if (translated.trim().isNotEmpty &&
        (translated != order.translatedText ||
            order.targetLanguage.toLowerCase() != cleanTarget.toLowerCase())) {
      WorkOrderModel? updatedOrder;
      _workOrders = _workOrders.map((o) {
        if (o.id == order.id) {
          updatedOrder = o.copyWith(
            translatedText: translated,
            targetLanguage: cleanTarget,
          );
          return updatedOrder!;
        }
        return o;
      }).toList();
      _ordersCtrl.add(_workOrders);

      if (updatedOrder != null) {
        try {
          await _db
              .collection('work_orders')
              .doc(order.id)
              .set(updatedOrder!.toMap(), SetOptions(merge: true));
        } catch (e) {
          debugPrint('Translation persist notice: $e');
        }
      }
    }

    return translated;
  }

  Future<void> _recalculateDoorStatus(
    String doorNumber, {
    String? apartmentId,
  }) async {
    final doorOrders = getOrdersForDoor(doorNumber, apartmentId: apartmentId);
    final activeOrders = doorOrders
        .where((o) =>
            o.status != 'completed' &&
            o.status != 'cancelled' &&
            o.status != 'rejected')
        .toList();

    String newColor = 'grey';
    if (activeOrders
        .any((o) => o.status == 'in_progress' || o.status == 'paused')) {
      newColor = 'blue';
    } else if (activeOrders.any((o) => o.isUrgent)) {
      newColor = 'red';
    } else if (activeOrders.isNotEmpty) {
      newColor = 'orange';
    }

    final updatedHouses = <HouseUnitModel>[];
    for (int i = 0; i < _houses.length; i++) {
      final h = _houses[i];
      final matchesApt = apartmentId == null ||
          apartmentId.isEmpty ||
          matchesApartment(
            itemApartmentId: h.apartmentId,
            itemApartmentName: h.apartmentName,
            userApartmentId: apartmentId,
          );
      if (matchesApt &&
          h.doorNumber.toUpperCase() == doorNumber.toUpperCase()) {
        final updated = h.copyWith(
          currentStatus: newColor,
          pendingRequestsCount: activeOrders.length,
        );
        _houses[i] = updated;
        updatedHouses.add(updated);
      }
    }
    _housesCtrl.add(_houses);

    for (final h in updatedHouses) {
      await _db
          .collection('houses')
          .doc(h.id)
          .set(h.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> startWorkOrder({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    WorkOrderModel? updatedOrder;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
        updatedOrder = o.copyWith(
          status: 'in_progress',
          assignedBaiyaId: baiyaId,
          assignedBaiyaName: baiyaName,
          isAvailableForOtherBaiya: false,
        );
        return updatedOrder!;
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);

    if (updatedOrder != null) {
      await _db
          .collection('work_orders')
          .doc(orderId)
          .set(updatedOrder!.toMap(), SetOptions(merge: true));
    }
    await _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
  }

  Future<void> pauseWorkOrder({
    required String orderId,
    required String doorNumber,
    required int elapsedSeconds,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    WorkOrderModel? updatedOrder;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
        updatedOrder = o.copyWith(
          status: 'paused',
          elapsedSeconds: elapsedSeconds,
        );
        return updatedOrder!;
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);

    if (updatedOrder != null) {
      await _db
          .collection('work_orders')
          .doc(orderId)
          .set(updatedOrder!.toMap(), SetOptions(merge: true));
    }
    await _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
  }

  Future<void> continueWorkOrder({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    WorkOrderModel? updatedOrder;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
        updatedOrder = o.copyWith(
          status: 'in_progress',
          assignedBaiyaId: baiyaId,
          assignedBaiyaName: baiyaName,
          isAvailableForOtherBaiya: false,
        );
        return updatedOrder!;
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);

    if (updatedOrder != null) {
      await _db
          .collection('work_orders')
          .doc(orderId)
          .set(updatedOrder!.toMap(), SetOptions(merge: true));
    }
    await _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
  }

  Future<void> completeWorkOrderById({
    required String orderId,
    required String doorNumber,
    required int elapsedSeconds,
    required String baiyaId,
    required String baiyaName,
    String? remarks,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    WorkOrderModel? updatedOrder;
    final durationMins = (elapsedSeconds / 60).ceil().clamp(5, 180);
    final formattedNow = DateFormat('MMM d, h:mm a').format(DateTime.now());

    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
        final computedPay =
            (o.estimatedPay + (durationMins > 20 ? 10 : 0)).clamp(25, 500);
        updatedOrder = o.copyWith(
          status: 'completed',
          assignedBaiyaId: baiyaId,
          assignedBaiyaName: baiyaName,
          elapsedSeconds: elapsedSeconds,
          finalPay: computedPay,
          completedAt: formattedNow,
          completionRemarks: remarks ?? 'Completed via Baiya Mobile App',
          isAvailableForOtherBaiya: false,
        );
        return updatedOrder!;
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);

    if (updatedOrder != null) {
      await _db
          .collection('work_orders')
          .doc(orderId)
          .set(updatedOrder!.toMap(), SetOptions(merge: true));
      await _syncCompletedOrderBillingAndSettlement(updatedOrder!);
    }
    await _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
  }

  /// Automatically syncs completed work order earnings and expenses into
  /// Firestore `baiya_settlements` and `owner_bills` collections.
  Future<void> _syncCompletedOrderBillingAndSettlement(
    WorkOrderModel completedOrder,
  ) async {
    try {
      final monthKey = DateFormat('yyyy-MM').format(DateTime.now());
      final baiyaId = completedOrder.assignedBaiyaId ?? 'unassigned';
      final settlementId = 'settle_${baiyaId}_$monthKey';
      final servicePay = completedOrder.finalPay ?? completedOrder.estimatedPay;

      final baiyaOrders = _workOrders.where((o) {
        return o.status == 'completed' &&
            (o.assignedBaiyaId == baiyaId ||
                o.apartmentId == completedOrder.apartmentId);
      }).toList();
      final totalBaiyaEarned = baiyaOrders.fold<int>(
        0,
        (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
      );
      final totalPlatformFees = baiyaOrders.fold<int>(
        0,
        (sum, o) => sum + o.platformFee,
      );

      await _db.collection('baiya_settlements').doc(settlementId).set({
        'id': settlementId,
        'baiyaId': baiyaId,
        'baiyaName': completedOrder.assignedBaiyaName ?? 'Baiya',
        'apartmentId': completedOrder.apartmentId,
        'apartmentName': completedOrder.apartmentName,
        'month': monthKey,
        'totalJobsCompleted': baiyaOrders.length,
        'totalEarnings': totalBaiyaEarned,
        'platformFeeDeducted': 0,
        'netPayable': totalBaiyaEarned,
        'platformFeeGenerated': totalPlatformFees,
        'lastOrderAmount': servicePay,
        'paymentStatus': 'pending',
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));

      final ownerKey = completedOrder.ownerId.isNotEmpty
          ? completedOrder.ownerId
          : '${completedOrder.apartmentId}_${completedOrder.doorNumber}';
      final billId = 'bill_${ownerKey}_$monthKey';
      final ownerOrders = _workOrders.where((o) {
        return o.status == 'completed' &&
            (o.ownerId == completedOrder.ownerId ||
                (o.apartmentId == completedOrder.apartmentId &&
                    o.doorNumber.toUpperCase() ==
                        completedOrder.doorNumber.toUpperCase()));
      }).toList();
      final ownerServiceCharges = ownerOrders.fold<int>(
        0,
        (sum, o) => sum + (o.finalPay ?? o.estimatedPay),
      );
      final ownerPlatformFees = ownerOrders.fold<int>(
        0,
        (sum, o) => sum + o.platformFee,
      );

      await _db.collection('owner_bills').doc(billId).set({
        'id': billId,
        'ownerId': completedOrder.ownerId,
        'ownerName': completedOrder.ownerName,
        'apartmentId': completedOrder.apartmentId,
        'apartmentName': completedOrder.apartmentName,
        'doorNumber': completedOrder.doorNumber,
        'month': monthKey,
        'totalJobs': ownerOrders.length,
        'serviceCharges': ownerServiceCharges,
        'platformFees': ownerPlatformFees,
        'totalBillAmount': ownerServiceCharges + ownerPlatformFees,
        'outstandingAmount': ownerServiceCharges + ownerPlatformFees,
        'paymentStatus': 'pending',
        'updatedAt': DateTime.now().toIso8601String(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Billing/settlement Firestore sync notice: $e');
    }
  }

  /// Syncs monthly settlement or billing summary to Firestore when generating a PDF report.
  Future<void> syncMonthlyReportToFirestore({
    required String collectionName,
    required String docId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      await _db.collection(collectionName).doc(docId).set(
        {
          ...payload,
          'updatedAt': DateTime.now().toIso8601String(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Report Firestore sync notice: $e');
    }
  }

  Future<void> rejectWorkOrderForOtherBaiya({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
    required String reason,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    WorkOrderModel? updatedOrder;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
        updatedOrder = o.copyWith(
          status: 'new',
          clearAssignedBaiya: true,
          rejectedByBaiyaId: baiyaId,
          rejectedByBaiyaName: baiyaName,
          rejectionReason: reason.trim().isEmpty
              ? 'Unavailable — Released for another Baiya'
              : reason.trim(),
          isAvailableForOtherBaiya: true,
        );
        return updatedOrder!;
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);

    if (updatedOrder != null) {
      await _db
          .collection('work_orders')
          .doc(orderId)
          .set(updatedOrder!.toMap(), SetOptions(merge: true));
    }
    await _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
  }

  Future<bool> cancelRequestByOwner({
    required String orderId,
    required String doorNumber,
    String? apartmentId,
  }) async {
    final target = _workOrders.where((o) => o.id == orderId).toList();
    if (target.isEmpty) return false;
    if (!target.first.canOwnerCancel) {
      return false;
    }

    final resolvedAptId = apartmentId ?? target.first.apartmentId;
    WorkOrderModel? updatedOrder;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        updatedOrder = o.copyWith(
          status: 'cancelled',
          isAvailableForOtherBaiya: false,
        );
        return updatedOrder!;
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);

    if (updatedOrder != null) {
      await _db
          .collection('work_orders')
          .doc(orderId)
          .set(updatedOrder!.toMap(), SetOptions(merge: true));
    }
    await _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
    return true;
  }

  Future<void> submitHouseOwnerRequest({
    required String apartmentId,
    String? apartmentName,
    String? blockName,
    required String houseId,
    required String doorNumber,
    required String ownerId,
    required String ownerName,
    required String text,
    String originalLanguage = 'Tamil',
    bool isUrgent = false,
    bool hasVoiceRecording = false,
  }) async {
    final now = DateTime.now();
    final docId = 'wo_${now.millisecondsSinceEpoch}';
    final reqNum = 1000 + _workOrders.length + 1;

    // Resolve canonical apartment & house unit so cross-app sync always matches
    final apt = getApartmentById(apartmentId, apartmentName: apartmentName);
    final resolvedAptId = (apt?.id.isNotEmpty == true)
        ? apt!.id
        : (apartmentId.trim().isNotEmpty ? apartmentId.trim() : 'apt_default');
    final house = getHouseByDoor(
      doorNumber,
      apartmentId: resolvedAptId,
      apartmentName: apartmentName ?? apt?.name,
    );
    final resolvedAptName = (apt?.name.isNotEmpty == true)
        ? apt!.name
        : (apartmentName?.trim().isNotEmpty == true
            ? apartmentName!.trim()
            : (house?.apartmentName ?? 'Apartment'));
    final resolvedDoor = doorNumber.trim().isNotEmpty
        ? doorNumber.trim().toUpperCase()
        : (house?.doorNumber ?? '101');
    final resolvedBlock = (blockName?.trim().isNotEmpty == true)
        ? blockName!.trim()
        : (house?.floorName ?? 'Block A');
    final resolvedHouseId = (house?.id.isNotEmpty == true)
        ? house!.id
        : (houseId.trim().isNotEmpty
            ? houseId.trim()
            : 'house_${resolvedAptId}_$resolvedDoor');
    final resolvedOwnerId =
        ownerId.trim().isNotEmpty ? ownerId.trim() : 'owner_$resolvedDoor';
    final resolvedOwnerName =
        ownerName.trim().isNotEmpty ? ownerName.trim() : 'Owner ($resolvedDoor)';

    final cleanText = text.trim();
    final formattedTime = DateFormat('MMM d, h:mm a').format(now);

    // Find the preferred language of the Baiya assigned to this apartment (defaults to Hindi)
    final apartmentBaiyas = _accounts
        .where((a) =>
            a.role == 'baiya' &&
            matchesApartment(
              itemApartmentId: a.apartmentId ?? '',
              itemApartmentName: a.apartmentName,
              userApartmentId: resolvedAptId,
              userApartmentName: resolvedAptName,
            ))
        .toList();
    final defaultTargetLang = apartmentBaiyas.isNotEmpty
        ? apartmentBaiyas.first.preferredLanguage
        : 'Hindi';

    // Ensure owner text is in native script (e.g. Tamil script தமிழ்) if owner language is Tamil
    final nativeOriginalText = await TranslationService().ensureNativeScript(
      recognizedText: cleanText,
      language: originalLanguage,
    );

    // Translate ONLY the owner's spoken words into Baiya's language (no extra prefix)
    final translatedForBaiya = await TranslationService().translateText(
      text: nativeOriginalText,
      sourceLanguage: originalLanguage,
      targetLanguage: defaultTargetLang,
    );

    final newOrder = WorkOrderModel(
      id: docId,
      requestId: 'REQ-$reqNum',
      apartmentId: resolvedAptId,
      apartmentName: resolvedAptName,
      blockName: resolvedBlock,
      houseId: resolvedHouseId,
      doorNumber: resolvedDoor,
      ownerId: resolvedOwnerId,
      ownerName: resolvedOwnerName,
      originalText: nativeOriginalText,
      originalLanguage: originalLanguage,
      translatedText: translatedForBaiya,
      targetLanguage: defaultTargetLang,
      status: 'new',
      isUrgent: isUrgent,
      hasVoiceRecording: hasVoiceRecording,
      estimatedPay: isUrgent ? 65 : 45,
      createdAt: formattedTime,
    );

    _workOrders = [newOrder, ..._workOrders];
    _ordersCtrl.add(_workOrders);

    await _db.collection('work_orders').doc(docId).set(newOrder.toMap());
    await _recalculateDoorStatus(resolvedDoor, apartmentId: resolvedAptId);
  }
}

final firestoreRepositoryProvider = Provider<BaiyaFirestoreRepository>(
  (ref) {
    final repo = BaiyaFirestoreRepository();
    ref.onDispose(repo.dispose);
    return repo;
  },
);
