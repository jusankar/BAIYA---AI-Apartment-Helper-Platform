import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../firebase_options.dart';
import '../models/work_order_model.dart';

class BaiyaFirestoreRepository {
  BaiyaFirestoreRepository() {
    _houses = List<HouseUnitModel>.from(fallbackHouses);
    _workOrders = List<WorkOrderModel>.from(initialWorkOrders);
    _accounts = List<AppUserModel>.from(initialAccounts);
  }

  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
      );

  late List<HouseUnitModel> _houses;
  late List<WorkOrderModel> _workOrders;
  late List<AppUserModel> _accounts;

  final StreamController<List<HouseUnitModel>> _housesCtrl =
      StreamController<List<HouseUnitModel>>.broadcast();
  final StreamController<List<WorkOrderModel>> _ordersCtrl =
      StreamController<List<WorkOrderModel>>.broadcast();
  final StreamController<List<AppUserModel>> _accountsCtrl =
      StreamController<List<AppUserModel>>.broadcast();

  static const List<AppUserModel> initialAccounts = [
    AppUserModel(
      uid: 'user_admin_main',
      name: 'BAIYA Platform Admin',
      email: 'baiya@admin.com',
      password: 'admin123',
      role: 'admin',
      preferredLanguage: 'English',
      apartmentId: 'apt_green_valley',
    ),
    AppUserModel(
      uid: 'user_baiya_1',
      name: 'Ramesh Kumar (Baiya)',
      email: 'baiya@greenvalley.com',
      password: 'baiya123',
      role: 'baiya',
      preferredLanguage: 'Hindi',
      apartmentId: 'apt_green_valley',
    ),
    AppUserModel(
      uid: 'user_owner_g2',
      name: 'Lakshmi Narayanan',
      email: 'g2@owner.com',
      password: 'owner123',
      role: 'house_owner',
      preferredLanguage: 'Tamil',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G2',
      doorNumber: 'G2',
    ),
    AppUserModel(
      uid: 'user_owner_f1',
      name: 'Anitha Sundar',
      email: 'f1@owner.com',
      password: 'owner123',
      role: 'house_owner',
      preferredLanguage: 'Tamil',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_F1',
      doorNumber: 'F1',
    ),
  ];

  static const List<HouseUnitModel> fallbackHouses = [
    HouseUnitModel(id: 'house_gv_G1', apartmentId: 'apt_green_valley', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G1', ownerName: 'Subramanian V', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_G2', apartmentId: 'apt_green_valley', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G2', ownerName: 'Lakshmi Narayanan', currentStatus: 'orange', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_G3', apartmentId: 'apt_green_valley', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G3', ownerName: 'Meenakshi K', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_G4', apartmentId: 'apt_green_valley', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G4', ownerName: 'Kavitha Hegde', currentStatus: 'green', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_F1', apartmentId: 'apt_green_valley', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F1', ownerName: 'Anitha Sundar', currentStatus: 'orange', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_F2', apartmentId: 'apt_green_valley', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F2', ownerName: 'Deepak Nair', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_F3', apartmentId: 'apt_green_valley', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F3', ownerName: 'Priya Menon', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_F4', apartmentId: 'apt_green_valley', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F4', ownerName: 'Karthik R', currentStatus: 'green', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_S1', apartmentId: 'apt_green_valley', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S1', ownerName: 'Venkatesh Iyer', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_S2', apartmentId: 'apt_green_valley', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S2', ownerName: 'Bala Murugan', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_S3', apartmentId: 'apt_green_valley', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S3', ownerName: 'Srinivas Rao', currentStatus: 'blue', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_S4', apartmentId: 'apt_green_valley', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S4', ownerName: 'Geetha Krishnan', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_T1', apartmentId: 'apt_green_valley', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T1', ownerName: 'Harish Kumar', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_T2', apartmentId: 'apt_green_valley', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T2', ownerName: 'Rajesh Sharma', currentStatus: 'red', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_T3', apartmentId: 'apt_green_valley', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T3', ownerName: 'Nandini P', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_T4', apartmentId: 'apt_green_valley', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T4', ownerName: 'Arunachalam M', currentStatus: 'grey', pendingRequestsCount: 0),
  ];

  static const List<WorkOrderModel> initialWorkOrders = [
    WorkOrderModel(
      id: 'wo_gv_G2',
      requestId: 'REQ-2026-101',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G2',
      doorNumber: 'G2',
      ownerId: 'user_owner_g2',
      ownerName: 'Lakshmi Narayanan',
      originalText: 'தயவுசெய்து ஆவின் பால் 2 பாக்கெட் மற்றும் காய்கறி கடையில் 1 கிலோ தக்காளி வாங்கி வரவும்.',
      originalLanguage: 'Tamil',
      translatedText: 'कृपया आविंन दूध के 2 पैकेट और सब्ज़ी की दुकान से 1 किलो टमाटर ले आएं। (Please bring 2 packets of Aavin milk and 1kg tomatoes from the vegetable shop.)',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 45,
      createdAt: '10 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_gv_F1',
      requestId: 'REQ-2026-102',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_F1',
      doorNumber: 'F1',
      ownerId: 'user_owner_f1',
      ownerName: 'Anitha Sundar',
      originalText: 'Please collect 2 heavy 25L Bisleri water cans from the gate and bring them up to First Floor F1.',
      originalLanguage: 'English',
      translatedText: 'कृपया गेट से 25 लीटर की 2 पानी की कैन उठाकर फर्स्ट फ्लोर F1 पर ले आएं। (Collect 2 heavy 25L Bisleri water cans from the gate to First Floor F1.)',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 55,
      createdAt: '18 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_gv_S3',
      requestId: 'REQ-2026-103',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_S3',
      doorNumber: 'S3',
      ownerId: 'user_owner_s3',
      ownerName: 'Srinivas Rao',
      originalText: 'ദയവായി ഇലക്ട്രിസിറ്റി ബിൽ ഓഫീസിൽ പോയി അടയ്ക്കുക, രസീത് കൊണ്ടുവരിക.',
      originalLanguage: 'Malayalam',
      translatedText: 'कृपया बिजली ऑफिस जाकर बिजली का बिल जमा करें और रसीद ले आएं। (Please pay the electricity bill at the EB office counter and bring the receipt.)',
      targetLanguage: 'Hindi',
      status: 'in_progress',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 65,
      createdAt: '25 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_gv_T2',
      requestId: 'REQ-2026-104',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_T2',
      doorNumber: 'T2',
      ownerId: 'user_owner_t2',
      ownerName: 'Rajesh Sharma',
      originalText: 'URGENT: Please go to Apollo Pharmacy immediately and bring BP & diabetes medicines as per prescription at door T2.',
      originalLanguage: 'English',
      translatedText: 'अत्यावश्यक (URGENT): कृपया तुरंत अपोलो फार्मेसी जाएं और T2 दरवाजे से पर्ची लेकर बीपी और शुगर की दवाई लाएं। (Urgent Apollo Pharmacy medicine pickup for T2.)',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: true,
      hasVoiceRecording: true,
      estimatedPay: 75,
      createdAt: '5 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_gv_G4',
      requestId: 'REQ-2026-099',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G4',
      doorNumber: 'G4',
      ownerId: 'user_owner_g4',
      ownerName: 'Kavitha Hegde',
      originalText: 'Ironing shop parcel pickup — 12 clothes from Sri Sai Laundry.',
      originalLanguage: 'English',
      translatedText: 'श्री साईं लॉन्ड्री से 12 प्रेस किए हुए कपड़े लेकर G4 में पहुंचाएं। (Ironing shop parcel pickup — 12 clothes.)',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 40,
      finalPay: 40,
      createdAt: 'Today, 9:30 AM',
    ),
    WorkOrderModel(
      id: 'wo_gv_F4',
      requestId: 'REQ-2026-100',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_F4',
      doorNumber: 'F4',
      ownerId: 'user_owner_f4',
      ownerName: 'Karthik R',
      originalText: 'Deliver Amazon parcel from security desk to door F4.',
      originalLanguage: 'English',
      translatedText: 'सिक्योरिटी गेट से अमेज़न पार्सल लेकर दरवाजा F4 पर पहुंचाएं। (Deliver Amazon parcel from security desk to F4.)',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      hasVoiceRecording: false,
      estimatedPay: 30,
      finalPay: 30,
      createdAt: 'Today, 10:15 AM',
    ),
  ];

  List<AppUserModel> get accounts => List.unmodifiable(_accounts);
  List<HouseUnitModel> get currentHouses => List.unmodifiable(_houses);
  List<WorkOrderModel> get currentWorkOrders => List.unmodifiable(_workOrders);

  Stream<List<AppUserModel>> watchAccounts() async* {
    yield _accounts;
    yield* _accountsCtrl.stream;
  }

  AppUserModel? authenticate(String email, String password) {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();
    for (final acc in _accounts) {
      if (acc.email.toLowerCase() == cleanEmail && acc.password == cleanPass) {
        return acc;
      }
    }
    return null;
  }

  Future<AppUserModel> createAccount({
    required String name,
    required String email,
    required String password,
    required String role, // 'baiya' | 'house_owner'
    required String preferredLanguage,
    String? doorNumber,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final existingIdx =
        _accounts.indexWhere((a) => a.email.toLowerCase() == cleanEmail);

    final uid = existingIdx >= 0
        ? _accounts[existingIdx].uid
        : 'user_${role}_${DateTime.now().millisecondsSinceEpoch}';
    final assignedDoor = role == 'house_owner' ? (doorNumber ?? 'G1') : null;
    final assignedHouseId =
        assignedDoor != null ? 'house_gv_$assignedDoor' : null;

    final newUser = AppUserModel(
      uid: uid,
      name: name.trim(),
      email: cleanEmail,
      password: password.trim(),
      role: role,
      preferredLanguage: preferredLanguage,
      apartmentId: 'apt_green_valley',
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

    // If House Owner account created for a specific door, update the house ownerName
    if (role == 'house_owner' && assignedDoor != null) {
      _houses = _houses.map((h) {
        if (h.doorNumber == assignedDoor) {
          return h.copyWith(ownerName: name.trim());
        }
        return h;
      }).toList();
      _housesCtrl.add(_houses);
    }

    // Best-effort Firestore sync
    try {
      await _db.collection('users').doc(newUser.uid).set(newUser.toMap());
    } catch (_) {}

    return newUser;
  }

  Future<void> deleteAccount(String uid) async {
    _accounts = _accounts.where((a) => a.uid != uid).toList();
    _accountsCtrl.add(_accounts);
    try {
      await _db.collection('users').doc(uid).delete();
    } catch (_) {}
  }

  Stream<List<HouseUnitModel>> watchApartmentHouses(String apartmentId) async* {
    yield _houses;
    yield* _housesCtrl.stream;
  }

  Stream<List<WorkOrderModel>> watchWorkOrders() async* {
    yield _workOrders;
    yield* _ordersCtrl.stream;
  }

  HouseUnitModel getHouseByDoor(String doorNumber) {
    return _houses.firstWhere(
      (h) => h.doorNumber.toUpperCase() == doorNumber.toUpperCase(),
      orElse: () => _houses.first,
    );
  }

  List<WorkOrderModel> getOrdersForDoor(String doorNumber) {
    return _workOrders
        .where((o) => o.doorNumber.toUpperCase() == doorNumber.toUpperCase())
        .toList();
  }

  /// Update door box status color & work order status when Baiya changes status
  Future<void> updateDoorAndOrderStatus({
    required String doorNumber,
    required String newGridColor, // 'orange' | 'blue' | 'green' | 'red' | 'grey'
    String? workOrderId,
    String? remarks,
    int? finalPay,
  }) async {
    String mappedOrderStatus = 'new';
    bool isUrgent = false;
    int pendingCount = 1;

    switch (newGridColor) {
      case 'orange':
        mappedOrderStatus = 'new';
        isUrgent = false;
        pendingCount = 1;
        break;
      case 'blue':
        mappedOrderStatus = 'in_progress';
        isUrgent = false;
        pendingCount = 1;
        break;
      case 'red':
        mappedOrderStatus = 'new';
        isUrgent = true;
        pendingCount = 1;
        break;
      case 'green':
        mappedOrderStatus = 'completed';
        isUrgent = false;
        pendingCount = 0;
        break;
      case 'grey':
      default:
        mappedOrderStatus = 'cancelled';
        isUrgent = false;
        pendingCount = 0;
        break;
    }

    // Update or create WorkOrder for this door
    final doorOrders = getOrdersForDoor(doorNumber);
    if (doorOrders.isNotEmpty) {
      final targetId = workOrderId ?? doorOrders.first.id;
      _workOrders = _workOrders.map((o) {
        if (o.id == targetId) {
          return o.copyWith(
            status: mappedOrderStatus,
            isUrgent: isUrgent,
            finalPay: newGridColor == 'green' ? (finalPay ?? o.estimatedPay) : o.finalPay,
          );
        }
        return o;
      }).toList();
    } else if (newGridColor != 'grey') {
      final house = getHouseByDoor(doorNumber);
      final newOrder = WorkOrderModel(
        id: 'wo_${doorNumber}_${DateTime.now().millisecondsSinceEpoch}',
        requestId: 'REQ-2026-${100 + _workOrders.length + 1}',
        apartmentId: house.apartmentId,
        houseId: house.id,
        doorNumber: doorNumber,
        ownerId: 'owner_$doorNumber',
        ownerName: house.ownerName ?? 'Resident ($doorNumber)',
        originalText: 'House Owner service request for Door [$doorNumber]',
        originalLanguage: 'English',
        translatedText: 'दरवाजा [$doorNumber] के लिए सेवा अनुरोध (Service request for Door [$doorNumber])',
        targetLanguage: 'Hindi',
        status: mappedOrderStatus,
        isUrgent: isUrgent,
        hasVoiceRecording: true,
        estimatedPay: 45,
        finalPay: newGridColor == 'green' ? 45 : null,
        createdAt: 'Just now',
      );
      _workOrders = [newOrder, ..._workOrders];
    }
    _ordersCtrl.add(_workOrders);

    // Update HouseUnit status color on the Baiya Grid
    _houses = _houses.map((h) {
      if (h.doorNumber.toUpperCase() == doorNumber.toUpperCase()) {
        return h.copyWith(
          currentStatus: newGridColor,
          pendingRequestsCount: pendingCount,
        );
      }
      return h;
    }).toList();
    _housesCtrl.add(_houses);

    // Best-effort Firestore sync
    try {
      final updatedHouse = getHouseByDoor(doorNumber);
      await _db.collection('houses').doc(updatedHouse.id).set(updatedHouse.toMap());
    } catch (_) {}
  }

  Future<void> submitHouseOwnerRequest({
    required String apartmentId,
    required String houseId,
    required String doorNumber,
    required String ownerId,
    required String ownerName,
    required String text,
    String originalLanguage = 'Tamil',
    bool isUrgent = false,
    bool hasVoiceRecording = false,
  }) async {
    final docId = 'wo_${DateTime.now().millisecondsSinceEpoch}';
    final reqNum = 100 + _workOrders.length + 1;
    final cleanText = text.trim().isEmpty
        ? 'Voice service request from Door [$doorNumber]'
        : text.trim();

    final newOrder = WorkOrderModel(
      id: docId,
      requestId: 'REQ-2026-$reqNum',
      apartmentId: apartmentId,
      houseId: houseId,
      doorNumber: doorNumber,
      ownerId: ownerId,
      ownerName: ownerName,
      originalText: cleanText,
      originalLanguage: originalLanguage,
      translatedText:
          'दरवाजा [$doorNumber] ($ownerName): "$cleanText" — कृपया सहायता प्रदान करें।',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: isUrgent,
      hasVoiceRecording: hasVoiceRecording,
      estimatedPay: isUrgent ? 65 : 45,
      createdAt: 'Just now',
    );

    _workOrders = [newOrder, ..._workOrders];
    _ordersCtrl.add(_workOrders);

    // Turn the door box Orange (or Red if urgent) on the Baiya Grid
    final newColor = isUrgent ? 'red' : 'orange';
    _houses = _houses.map((h) {
      if (h.doorNumber.toUpperCase() == doorNumber.toUpperCase()) {
        return h.copyWith(
          ownerName: ownerName,
          currentStatus: newColor,
          pendingRequestsCount: h.pendingRequestsCount + 1,
        );
      }
      return h;
    }).toList();
    _housesCtrl.add(_houses);

    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await _db.collection('work_orders').doc(docId).set({
        'id': docId,
        'requestId': newOrder.requestId,
        'apartmentId': apartmentId,
        'houseId': houseId,
        'doorNumber': doorNumber,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'originalText': cleanText,
        'originalLanguage': originalLanguage,
        'translatedText': newOrder.translatedText,
        'targetLanguage': 'Hindi',
        'status': 'new',
        'isUrgent': isUrgent,
        'createdAt': nowIso,
        'updatedAt': nowIso,
      });
    } catch (_) {}
  }

  Future<void> completeWorkOrder({
    required String workOrderId,
    required int durationMinutes,
    required double distanceKm,
    required double weightKg,
    required String physicalEffort,
    required bool unexpectedComplexityFlag,
    required String completionRemarks,
  }) async {
    final calculatedPay =
        (20 + (durationMinutes * 1.5) + (distanceKm * 8)).round().clamp(30, 250);
    await updateDoorAndOrderStatus(
      doorNumber: workOrderId,
      newGridColor: 'green',
      remarks: completionRemarks,
      finalPay: calculatedPay,
    );
  }
}

final firestoreRepositoryProvider = Provider<BaiyaFirestoreRepository>(
  (ref) => BaiyaFirestoreRepository(),
);
