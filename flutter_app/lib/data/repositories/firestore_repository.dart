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
      name: 'Ramesh Kumar (Baiya 1)',
      email: 'baiya@greenvalley.com',
      password: 'baiya123',
      role: 'baiya',
      preferredLanguage: 'Hindi',
      apartmentId: 'apt_green_valley',
    ),
    AppUserModel(
      uid: 'user_baiya_2',
      name: 'Suresh Yadav (Baiya 2)',
      email: 'suresh@baiya.com',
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
      preferredLanguage: 'English',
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
    // Active / Pending Requests
    WorkOrderModel(
      id: 'wo_gv_G2',
      requestId: 'REQ-2026-113',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G2',
      doorNumber: 'G2',
      ownerId: 'user_owner_g2',
      ownerName: 'Lakshmi Narayanan',
      originalText: 'தயவுசெய்து ஆவின் பால் 2 பாக்கெட் மற்றும் காய்கறி கடையில் 1 கிலோ தக்காளி வாங்கி வரவும்.',
      originalLanguage: 'Tamil',
      translatedText: 'कृपया आविंन दूध के 2 पैकेट और सब्ज़ी की दुकान से 1 किलो टमाटर ले आएं। Please bring 2 packets of Aavin milk and 1kg tomatoes.',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 45,
      createdAt: '10 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_gv_F1',
      requestId: 'REQ-2026-114',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_F1',
      doorNumber: 'F1',
      ownerId: 'user_owner_f1',
      ownerName: 'Anitha Sundar',
      originalText: 'Please collect 2 heavy 25L Bisleri water cans from the gate and bring them up to First Floor F1.',
      originalLanguage: 'English',
      translatedText: 'कृपया गेट से 25 लीटर की 2 पानी की कैन उठाकर फर्स्ट फ्लोर F1 पर ले आएं। Collect 2 heavy 25L water cans from the gate.',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 55,
      createdAt: '18 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_gv_S3',
      requestId: 'REQ-2026-115',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_S3',
      doorNumber: 'S3',
      ownerId: 'user_owner_s3',
      ownerName: 'Srinivas Rao',
      originalText: 'కరెంట్ బిల్లు కట్టి రండి, EB ఆఫీస్ 1.5 కి.మీ దూరంలో ఉంది.',
      originalLanguage: 'Telugu',
      translatedText: 'कृपया बिजली ऑफिस जाकर बिजली का बिल जमा करें और रसीद ले आएं। Please pay the electricity bill at the EB office counter.',
      targetLanguage: 'Hindi',
      status: 'in_progress',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 65,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 420,
      createdAt: '25 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_gv_T2',
      requestId: 'REQ-2026-116',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_T2',
      doorNumber: 'T2',
      ownerId: 'user_owner_t2',
      ownerName: 'Rajesh Sharma',
      originalText: 'URGENT: Please go to Apollo Pharmacy immediately and bring BP & diabetes medicines as per prescription at door T2.',
      originalLanguage: 'English',
      translatedText: 'अत्यावश्यक: कृपया तुरंत अपोलो फार्मेसी जाएं और T2 दरवाजे से पर्ची लेकर बीपी और शुगर की दवाई लाएं। Urgent Apollo Pharmacy medicine pickup.',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: true,
      hasVoiceRecording: true,
      estimatedPay: 75,
      createdAt: '5 mins ago',
    ),

    // 12 Completed Work Orders for Paginated "Work Done" History (Requirement 3)
    WorkOrderModel(
      id: 'wo_done_12',
      requestId: 'REQ-2026-112',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G4',
      doorNumber: 'G4',
      ownerId: 'user_owner_g4',
      ownerName: 'Kavitha Hegde',
      originalText: 'Ironing shop parcel pickup — 15 clothes from Sri Sai Laundry.',
      originalLanguage: 'Kannada',
      translatedText: 'श्री साईं लॉन्ड्री से 15 प्रेस किए हुए कपड़े लेकर G4 में पहुंचाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 50,
      finalPay: 55,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 1320,
      createdAt: 'Today, 09:10 AM',
      completedAt: 'Today, 09:32 AM',
      completionRemarks: 'Picked up all 15 ironed clothes cleanly.',
    ),
    WorkOrderModel(
      id: 'wo_done_11',
      requestId: 'REQ-2026-111',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_F4',
      doorNumber: 'F4',
      ownerId: 'user_owner_f4',
      ownerName: 'Karthik R',
      originalText: 'Deliver 2 Amazon boxes from main security gate to door F4.',
      originalLanguage: 'English',
      translatedText: 'सिक्योरिटी गेट से 2 अमेज़न पार्सल लेकर दरवाजा F4 पर पहुंचाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 30,
      finalPay: 30,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 480,
      createdAt: 'Today, 08:30 AM',
      completedAt: 'Today, 08:38 AM',
      completionRemarks: 'Delivered to F4.',
    ),
    WorkOrderModel(
      id: 'wo_done_10',
      requestId: 'REQ-2026-110',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G1',
      doorNumber: 'G1',
      ownerId: 'user_owner_g1',
      ownerName: 'Subramanian V',
      originalText: 'Morning newspaper, milk packets, and fresh coriander from corner market.',
      originalLanguage: 'Tamil',
      translatedText: 'सुबह का अखबार, दूध के पैकेट और ताज़ा धनिया पास के बाज़ार से लाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 35,
      finalPay: 35,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 780,
      createdAt: 'Yesterday, 07:15 AM',
      completedAt: 'Yesterday, 07:28 AM',
      completionRemarks: 'Delivered fresh milk and greens.',
    ),
    WorkOrderModel(
      id: 'wo_done_09',
      requestId: 'REQ-2026-109',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G2',
      doorNumber: 'G2',
      ownerId: 'user_owner_g2',
      ownerName: 'Lakshmi Narayanan',
      originalText: 'Buy 10kg Ponni rice bag and 1L gingelly oil from Nilgiris supermarket.',
      originalLanguage: 'Tamil',
      translatedText: 'नीलगिरि सुपरमार्केट से 10 किलो चावल की बोरी और 1 लीटर तिल का तेल लाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 80,
      finalPay: 85,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 2100,
      createdAt: 'Yesterday, 11:00 AM',
      completedAt: 'Yesterday, 11:35 AM',
      completionRemarks: 'Carried 10kg rice bag to G2.',
    ),
    WorkOrderModel(
      id: 'wo_done_08',
      requestId: 'REQ-2026-108',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_G3',
      doorNumber: 'G3',
      ownerId: 'user_owner_g3',
      ownerName: 'Meenakshi K',
      originalText: 'Assist with moving old wooden bookshelf to store room.',
      originalLanguage: 'Tamil',
      translatedText: 'पुरानी लकड़ी की बुकशेल्फ़ को स्टोर रूम में शिफ्ट करने में मदद करें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 60,
      finalPay: 60,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 1200,
      createdAt: 'Yesterday, 04:00 PM',
      completedAt: 'Yesterday, 04:20 PM',
      completionRemarks: 'Shifted safely.',
    ),
    WorkOrderModel(
      id: 'wo_done_07',
      requestId: 'REQ-2026-107',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_F2',
      doorNumber: 'F2',
      ownerId: 'user_owner_f2',
      ownerName: 'Deepak Nair',
      originalText: 'Drop dry-cleaning suits at FabCare Dry Cleaners 1.2 km away.',
      originalLanguage: 'Malayalam',
      translatedText: '1.2 किमी दूर फैबकेयर ड्राई क्लीनर्स में सूट देकर रसीद ले आएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 55,
      finalPay: 55,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 1500,
      createdAt: '2 days ago',
      completedAt: '2 days ago',
      completionRemarks: 'Handed over receipt to owner.',
    ),
    WorkOrderModel(
      id: 'wo_done_06',
      requestId: 'REQ-2026-106',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_F3',
      doorNumber: 'F3',
      ownerId: 'user_owner_f3',
      ownerName: 'Priya Menon',
      originalText: 'Bring 2kg apples, bananas, and pomegranates from Pazhamudir Nilayam.',
      originalLanguage: 'English',
      translatedText: 'फल की दुकान से 2 किलो सेब, केले और अनार खरीदकर F3 में लाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 45,
      finalPay: 50,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 1380,
      createdAt: '2 days ago',
      completedAt: '2 days ago',
      completionRemarks: 'Fresh fruits delivered.',
    ),
    WorkOrderModel(
      id: 'wo_done_05',
      requestId: 'REQ-2026-105',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_S1',
      doorNumber: 'S1',
      ownerId: 'user_owner_s1',
      ownerName: 'Venkatesh Iyer',
      originalText: 'Accompany senior citizen for evening walk inside park for 30 minutes.',
      originalLanguage: 'Tamil',
      translatedText: 'बुजुर्ग निवासी को पार्क में 30 मिनट शाम की सैर कराने में साथ दें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 65,
      finalPay: 65,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 1800,
      createdAt: '3 days ago',
      completedAt: '3 days ago',
      completionRemarks: '30 mins evening walk completed safely.',
    ),
    WorkOrderModel(
      id: 'wo_done_04',
      requestId: 'REQ-2026-104B',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_S2',
      doorNumber: 'S2',
      ownerId: 'user_owner_s2',
      ownerName: 'Bala Murugan',
      originalText: 'Replace empty LPG gas cylinder from balcony with full cylinder.',
      originalLanguage: 'Tamil',
      translatedText: 'खाली गैस सिलेंडर हटाकर भरा हुआ एलपीजी सिलेंडर किचन में लगाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 45,
      finalPay: 45,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 900,
      createdAt: '3 days ago',
      completedAt: '3 days ago',
      completionRemarks: 'Checked regulator for leaks.',
    ),
    WorkOrderModel(
      id: 'wo_done_03',
      requestId: 'REQ-2026-103B',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_S4',
      doorNumber: 'S4',
      ownerId: 'user_owner_s4',
      ownerName: 'Geetha Krishnan',
      originalText: 'Buy medicines from MedPlus Pharmacy and bread loaf.',
      originalLanguage: 'Tamil',
      translatedText: 'मेडप्लस फार्मेसी से दवाई और ब्रेड का पैकेट लेकर S4 पर दें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 40,
      finalPay: 40,
      assignedBaiyaId: 'user_baiya_2',
      assignedBaiyaName: 'Suresh Yadav (Baiya 2)',
      elapsedSeconds: 1020,
      createdAt: '4 days ago',
      completedAt: '4 days ago',
      completionRemarks: 'Delivered bill and change.',
    ),
    WorkOrderModel(
      id: 'wo_done_02',
      requestId: 'REQ-2026-102B',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_T1',
      doorNumber: 'T1',
      ownerId: 'user_owner_t1',
      ownerName: 'Harish Kumar',
      originalText: 'Carry 3 travel suitcases from Third Floor T1 down to waiting cab.',
      originalLanguage: 'English',
      translatedText: 'तीसरी मंजिल T1 से 3 भारी सूटकेस नीचे टैक्सी तक पहुंचाने में मदद करें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 50,
      finalPay: 50,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 660,
      createdAt: '4 days ago',
      completedAt: '4 days ago',
      completionRemarks: 'Loaded into airport cab.',
    ),
    WorkOrderModel(
      id: 'wo_done_01',
      requestId: 'REQ-2026-101B',
      apartmentId: 'apt_green_valley',
      houseId: 'house_gv_T3',
      doorNumber: 'T3',
      ownerId: 'user_owner_t3',
      ownerName: 'Nandini P',
      originalText: 'Clean and arrange 12 flower pots on balcony.',
      originalLanguage: 'Telugu',
      translatedText: 'बालकनी में रखे 12 गमलों को व्यवस्थित करें और सफाई करें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 70,
      finalPay: 75,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Ramesh Kumar (Baiya 1)',
      elapsedSeconds: 2400,
      createdAt: '5 days ago',
      completedAt: '5 days ago',
      completionRemarks: 'All pots arranged.',
    ),
  ];

  List<AppUserModel> get accounts => List.unmodifiable(_accounts);
  List<HouseUnitModel> get currentHouses => List.unmodifiable(_houses);
  List<WorkOrderModel> get currentWorkOrders => List.unmodifiable(_workOrders);

  Stream<List<AppUserModel>> watchAccounts() async* {
    yield _accounts;
    yield* _accountsCtrl.stream;
  }

  Stream<List<HouseUnitModel>> watchApartmentHouses(String apartmentId) async* {
    yield _houses;
    yield* _housesCtrl.stream;
  }

  Stream<List<WorkOrderModel>> watchWorkOrders() async* {
    yield _workOrders;
    yield* _ordersCtrl.stream;
  }

  AppUserModel? authenticate(String email, String password) {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPass = password.trim();
    for (final acc in _accounts) {
      if (acc.email.toLowerCase() == cleanEmail &&
          acc.password == cleanPass &&
          acc.isActive) {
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

    if (role == 'house_owner' && assignedDoor != null) {
      _houses = _houses.map((h) {
        if (h.doorNumber == assignedDoor) {
          return h.copyWith(ownerName: name.trim());
        }
        return h;
      }).toList();
      _housesCtrl.add(_houses);
    }

    try {
      await _db.collection('users').doc(newUser.uid).set(newUser.toMap());
    } catch (_) {}

    return newUser;
  }

  Future<void> updateUserLanguage(String uid, String newLanguage) async {
    _accounts = _accounts.map((a) {
      if (a.uid == uid) {
        return a.copyWith(preferredLanguage: newLanguage);
      }
      return a;
    }).toList();
    _accountsCtrl.add(_accounts);
  }

  Future<void> deleteAccount(String uid) async {
    _accounts = _accounts.where((a) => a.uid != uid).toList();
    _accountsCtrl.add(_accounts);
    try {
      await _db.collection('users').doc(uid).delete();
    } catch (_) {}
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

  /// Recalculate a door box's status color based on its work orders
  void _recalculateDoorStatus(String doorNumber) {
    final doorOrders = getOrdersForDoor(doorNumber);
    final activeOrders = doorOrders
        .where((o) =>
            o.status == 'new' ||
            o.status == 'in_progress' ||
            o.status == 'paused')
        .toList();

    String newColor = 'grey';
    if (activeOrders.any((o) => o.status == 'in_progress' || o.status == 'paused')) {
      newColor = 'blue';
    } else if (activeOrders.any((o) => o.isUrgent)) {
      newColor = 'red';
    } else if (activeOrders.any((o) => o.status == 'new')) {
      newColor = 'orange';
    } else if (doorOrders.any((o) => o.status == 'completed')) {
      newColor = 'green';
    }

    _houses = _houses.map((h) {
      if (h.doorNumber.toUpperCase() == doorNumber.toUpperCase()) {
        return h.copyWith(
          currentStatus: newColor,
          pendingRequestsCount: activeOrders.length,
        );
      }
      return h;
    }).toList();
    _housesCtrl.add(_houses);
  }

  /// Requirement 6: Baiya starts work -> assigns to Baiya, sets status 'in_progress', door box Blue
  Future<void> startWorkOrder({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
  }) async {
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'in_progress',
          assignedBaiyaId: baiyaId,
          assignedBaiyaName: baiyaName,
          isAvailableForOtherBaiya: false,
        );
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber);
  }

  /// Requirement 6: Baiya pauses work -> saves elapsedSeconds, sets status 'paused'
  Future<void> pauseWorkOrder({
    required String orderId,
    required String doorNumber,
    required int elapsedSeconds,
  }) async {
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'paused',
          elapsedSeconds: elapsedSeconds,
        );
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber);
  }

  /// Requirement 6: Baiya continues paused work -> sets status back to 'in_progress'
  Future<void> continueWorkOrder({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
  }) async {
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'in_progress',
          assignedBaiyaId: baiyaId,
          assignedBaiyaName: baiyaName,
          isAvailableForOtherBaiya: false,
        );
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber);
  }

  /// Requirement 6: Baiya completes work -> sets status 'completed', calculates final pay, adds to Work Done list
  Future<void> completeWorkOrderById({
    required String orderId,
    required String doorNumber,
    required int elapsedSeconds,
    required String baiyaId,
    required String baiyaName,
    String? remarks,
  }) async {
    final durationMins = (elapsedSeconds / 60).ceil().clamp(5, 180);
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        final computedPay = (o.estimatedPay + (durationMins > 20 ? 10 : 0))
            .clamp(25, 500);
        return o.copyWith(
          status: 'completed',
          assignedBaiyaId: baiyaId,
          assignedBaiyaName: baiyaName,
          elapsedSeconds: elapsedSeconds,
          finalPay: computedPay,
          completedAt: 'Just now',
          completionRemarks: remarks ?? 'Completed via Baiya Mobile App',
          isAvailableForOtherBaiya: false,
        );
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber);
  }

  /// Requirement 6: Baiya rejects work (if he can't do it) -> makes it available for other Baiya!
  Future<void> rejectWorkOrderForOtherBaiya({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
    required String reason,
  }) async {
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'new',
          clearAssignedBaiya: true,
          rejectedByBaiyaId: baiyaId,
          rejectedByBaiyaName: baiyaName,
          rejectionReason: reason.trim().isEmpty
              ? 'Unavailable — Released for another Baiya'
              : reason.trim(),
          isAvailableForOtherBaiya: true,
        );
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber);
  }

  /// Requirement 5: House Owner cancels request if work has NOT started yet (status == 'new')
  Future<bool> cancelRequestByOwner({
    required String orderId,
    required String doorNumber,
  }) async {
    final target = _workOrders.where((o) => o.id == orderId).toList();
    if (target.isEmpty) return false;
    if (!target.first.canOwnerCancel) {
      return false; // Cannot cancel once work has started ('in_progress', 'paused', 'completed')
    }

    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'cancelled',
          isAvailableForOtherBaiya: false,
        );
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber);
    return true;
  }

  /// Direct door box status update from Baiya Detail screen
  Future<void> updateDoorAndOrderStatus({
    required String doorNumber,
    required String newGridColor, // 'orange' | 'blue' | 'green' | 'red' | 'grey'
    String? workOrderId,
    String? remarks,
    int? finalPay,
  }) async {
    String mappedOrderStatus = 'new';
    bool isUrgent = false;

    switch (newGridColor) {
      case 'orange':
        mappedOrderStatus = 'new';
        isUrgent = false;
        break;
      case 'blue':
        mappedOrderStatus = 'in_progress';
        isUrgent = false;
        break;
      case 'red':
        mappedOrderStatus = 'new';
        isUrgent = true;
        break;
      case 'green':
        mappedOrderStatus = 'completed';
        isUrgent = false;
        break;
      case 'grey':
      default:
        mappedOrderStatus = 'cancelled';
        isUrgent = false;
        break;
    }

    final doorOrders = getOrdersForDoor(doorNumber);
    if (doorOrders.isNotEmpty) {
      final targetId = workOrderId ?? doorOrders.first.id;
      _workOrders = _workOrders.map((o) {
        if (o.id == targetId) {
          return o.copyWith(
            status: mappedOrderStatus,
            isUrgent: isUrgent,
            finalPay:
                newGridColor == 'green' ? (finalPay ?? o.estimatedPay) : o.finalPay,
            completedAt: newGridColor == 'green' ? 'Just now' : o.completedAt,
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
        translatedText:
            'दरवाजा [$doorNumber] के लिए सेवा अनुरोध। Service request for Door [$doorNumber].',
        targetLanguage: 'Hindi',
        status: mappedOrderStatus,
        isUrgent: isUrgent,
        hasVoiceRecording: true,
        estimatedPay: 45,
        finalPay: newGridColor == 'green' ? 45 : null,
        createdAt: 'Just now',
        completedAt: newGridColor == 'green' ? 'Just now' : null,
      );
      _workOrders = [newOrder, ..._workOrders];
    }
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber);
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
    _recalculateDoorStatus(doorNumber);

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
