import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../firebase_options.dart';
import '../models/work_order_model.dart';

class BaiyaFirestoreRepository {
  BaiyaFirestoreRepository() {
    _apartments = List<ApartmentModel>.from(initialApartments);
    _houses = List<HouseUnitModel>.from(fallbackHouses);
    _workOrders = List<WorkOrderModel>.from(initialWorkOrders);
    _accounts = List<AppUserModel>.from(initialAccounts);
  }

  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
      );

  late List<ApartmentModel> _apartments;
  late List<HouseUnitModel> _houses;
  late List<WorkOrderModel> _workOrders;
  late List<AppUserModel> _accounts;

  final StreamController<List<ApartmentModel>> _apartmentsCtrl =
      StreamController<List<ApartmentModel>>.broadcast();
  final StreamController<List<HouseUnitModel>> _housesCtrl =
      StreamController<List<HouseUnitModel>>.broadcast();
  final StreamController<List<WorkOrderModel>> _ordersCtrl =
      StreamController<List<WorkOrderModel>>.broadcast();
  final StreamController<List<AppUserModel>> _accountsCtrl =
      StreamController<List<AppUserModel>>.broadcast();

  static const List<ApartmentModel> initialApartments = [
    ApartmentModel(
      id: 'apt_doshi_manor',
      name: 'Doshi Manor',
      address: 'Poonamallee High Road, Chetpet, Chennai',
      isActive: true,
    ),
    ApartmentModel(
      id: 'apt_green_valley',
      name: 'Green Valley Apartments',
      address: '14th Cross, Anna Nagar West, Chennai',
      isActive: true,
    ),
  ];

  static const List<AppUserModel> initialAccounts = [
    AppUserModel(
      uid: 'user_admin_main',
      name: 'BAIYA Platform Admin',
      email: 'baiya@admin.com',
      password: 'admin123',
      role: 'admin',
      preferredLanguage: 'English',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
    ),
    AppUserModel(
      uid: 'user_baiya_doshi_1',
      name: 'Ramesh Kumar (Doshi Manor Baiya)',
      email: 'baiya@doshimanor.com',
      password: 'baiya123',
      role: 'baiya',
      preferredLanguage: 'Hindi',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
    ),
    AppUserModel(
      uid: 'user_baiya_1',
      name: 'Suresh Yadav (Green Valley Baiya)',
      email: 'baiya@greenvalley.com',
      password: 'baiya123',
      role: 'baiya',
      preferredLanguage: 'Hindi',
      apartmentId: 'apt_green_valley',
      apartmentName: 'Green Valley Apartments',
    ),
    AppUserModel(
      uid: 'user_owner_doshi_a2',
      name: 'Lakshmi Narayanan',
      email: 'a2@doshimanor.com',
      password: 'owner123',
      role: 'house_owner',
      preferredLanguage: 'Tamil',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'A Block',
      houseId: 'house_dm_A2',
      doorNumber: 'A2',
    ),
    AppUserModel(
      uid: 'user_owner_doshi_d3',
      name: 'Rajesh Sharma',
      email: 'd3@doshimanor.com',
      password: 'owner123',
      role: 'house_owner',
      preferredLanguage: 'Hindi',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'D Block',
      houseId: 'house_dm_D3',
      doorNumber: 'D3',
    ),
    AppUserModel(
      uid: 'user_owner_g2',
      name: 'Anitha Sundar',
      email: 'g2@owner.com',
      password: 'owner123',
      role: 'house_owner',
      preferredLanguage: 'Tamil',
      apartmentId: 'apt_green_valley',
      apartmentName: 'Green Valley Apartments',
      blockName: 'Ground Floor',
      houseId: 'house_gv_G2',
      doorNumber: 'G2',
    ),
  ];

  static const List<HouseUnitModel> fallbackHouses = [
    // 1. Doshi Manor Layout:
    // A Block (A1, A2, A3), B Block (B1, B2), C Block (C1, C2), D Block (D1, D2, D3, D4), E Block (E1, E2, E3, E4)
    HouseUnitModel(id: 'house_dm_A1', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'A Block', floorOrder: 0, doorNumber: 'A1', ownerName: 'Subramanian V', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_dm_A2', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'A Block', floorOrder: 0, doorNumber: 'A2', ownerName: 'Lakshmi Narayanan', currentStatus: 'orange', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_dm_A3', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'A Block', floorOrder: 0, doorNumber: 'A3', ownerName: 'Meenakshi K', currentStatus: 'green', pendingRequestsCount: 0),

    HouseUnitModel(id: 'house_dm_B1', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'B Block', floorOrder: 1, doorNumber: 'B1', ownerName: 'Anitha Sundar', currentStatus: 'orange', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_dm_B2', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'B Block', floorOrder: 1, doorNumber: 'B2', ownerName: 'Deepak Nair', currentStatus: 'grey', pendingRequestsCount: 0),

    HouseUnitModel(id: 'house_dm_C1', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'C Block', floorOrder: 2, doorNumber: 'C1', ownerName: 'Srinivas Rao', currentStatus: 'blue', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_dm_C2', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'C Block', floorOrder: 2, doorNumber: 'C2', ownerName: 'Priya Menon', currentStatus: 'grey', pendingRequestsCount: 0),

    HouseUnitModel(id: 'house_dm_D1', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'D Block', floorOrder: 3, doorNumber: 'D1', ownerName: 'Venkatesh Iyer', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_dm_D2', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'D Block', floorOrder: 3, doorNumber: 'D2', ownerName: 'Bala Murugan', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_dm_D3', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'D Block', floorOrder: 3, doorNumber: 'D3', ownerName: 'Rajesh Sharma', currentStatus: 'red', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_dm_D4', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'D Block', floorOrder: 3, doorNumber: 'D4', ownerName: 'Geetha Krishnan', currentStatus: 'green', pendingRequestsCount: 0),

    HouseUnitModel(id: 'house_dm_E1', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'E Block', floorOrder: 4, doorNumber: 'E1', ownerName: 'Harish Kumar', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_dm_E2', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'E Block', floorOrder: 4, doorNumber: 'E2', ownerName: 'Kavitha Hegde', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_dm_E3', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'E Block', floorOrder: 4, doorNumber: 'E3', ownerName: 'Nandini P', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_dm_E4', apartmentId: 'apt_doshi_manor', apartmentName: 'Doshi Manor', floorName: 'E Block', floorOrder: 4, doorNumber: 'E4', ownerName: 'Arunachalam M', currentStatus: 'grey', pendingRequestsCount: 0),

    // 2. Green Valley Apartments Layout:
    // Ground Floor (G1..G4), First Floor (F1..F4), Second Floor (S1..S4), Third Floor (T1..T4)
    HouseUnitModel(id: 'house_gv_G1', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G1', ownerName: 'Subramanian V', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_G2', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G2', ownerName: 'Anitha Sundar', currentStatus: 'orange', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_G3', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G3', ownerName: 'Meenakshi K', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_G4', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Ground Floor', floorOrder: 0, doorNumber: 'G4', ownerName: 'Kavitha Hegde', currentStatus: 'green', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_F1', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F1', ownerName: 'Karthik R', currentStatus: 'orange', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_F2', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F2', ownerName: 'Deepak Nair', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_F3', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F3', ownerName: 'Priya Menon', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_F4', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'First Floor', floorOrder: 1, doorNumber: 'F4', ownerName: 'Rohan Desai', currentStatus: 'green', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_S1', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S1', ownerName: 'Venkatesh Iyer', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_S2', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S2', ownerName: 'Bala Murugan', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_S3', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S3', ownerName: 'Srinivas Rao', currentStatus: 'blue', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_S4', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Second Floor', floorOrder: 2, doorNumber: 'S4', ownerName: 'Geetha Krishnan', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_T1', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T1', ownerName: 'Harish Kumar', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_T2', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T2', ownerName: 'Rajesh Sharma', currentStatus: 'red', pendingRequestsCount: 1),
    HouseUnitModel(id: 'house_gv_T3', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T3', ownerName: 'Nandini P', currentStatus: 'grey', pendingRequestsCount: 0),
    HouseUnitModel(id: 'house_gv_T4', apartmentId: 'apt_green_valley', apartmentName: 'Green Valley Apartments', floorName: 'Third Floor', floorOrder: 3, doorNumber: 'T4', ownerName: 'Arunachalam M', currentStatus: 'grey', pendingRequestsCount: 0),
  ];

  static const List<WorkOrderModel> initialWorkOrders = [
    // Active / Pending Requests for Doshi Manor
    WorkOrderModel(
      id: 'wo_dm_A2',
      requestId: 'REQ-2026-201',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'A Block',
      houseId: 'house_dm_A2',
      doorNumber: 'A2',
      ownerId: 'user_owner_doshi_a2',
      ownerName: 'Lakshmi Narayanan',
      originalText: 'தயவுசெய்து ஆவின் பால் 2 பாக்கெட் மற்றும் காய்கறி கடையில் 1 கிலோ தக்காளி வாங்கி வரவும்.',
      originalLanguage: 'Tamil',
      translatedText: 'कृपया आविंन दूध के 2 पैकेट और सब्ज़ी की दुकान से 1 किलो टमाटर ले आएं। Please bring 2 packets of Aavin milk and 1kg tomatoes to A Block A2.',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 45,
      createdAt: '10 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_dm_B1',
      requestId: 'REQ-2026-202',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'B Block',
      houseId: 'house_dm_B1',
      doorNumber: 'B1',
      ownerId: 'user_owner_doshi_b1',
      ownerName: 'Anitha Sundar',
      originalText: 'Please collect 2 heavy 25L Bisleri water cans from main security gate to B Block B1.',
      originalLanguage: 'English',
      translatedText: 'कृपया गेट से 25 लीटर की 2 पानी की कैन उठाकर B Block B1 पर ले आएं। Collect 2 heavy 25L water cans.',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 55,
      createdAt: '18 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_dm_C1',
      requestId: 'REQ-2026-203',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'C Block',
      houseId: 'house_dm_C1',
      doorNumber: 'C1',
      ownerId: 'user_owner_doshi_c1',
      ownerName: 'Srinivas Rao',
      originalText: 'కరెంట్ బిల్లు కట్టి రండి, EB ఆఫీస్ 1.5 కి.మీ దూరంలో ఉంది.',
      originalLanguage: 'Telugu',
      translatedText: 'कृपया बिजली ऑफिस जाकर बिजली का बिल जमा करें और रसीद C Block C1 में ले आएं। Pay electricity bill at EB office.',
      targetLanguage: 'Hindi',
      status: 'in_progress',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 65,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 420,
      createdAt: '25 mins ago',
    ),
    WorkOrderModel(
      id: 'wo_dm_D3',
      requestId: 'REQ-2026-204',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'D Block',
      houseId: 'house_dm_D3',
      doorNumber: 'D3',
      ownerId: 'user_owner_doshi_d3',
      ownerName: 'Rajesh Sharma',
      originalText: 'URGENT: Please go to Apollo Pharmacy immediately and bring BP & diabetes medicines to D Block D3.',
      originalLanguage: 'English',
      translatedText: 'अत्यावश्यक: कृपया तुरंत अपोलो फार्मेसी जाएं और D Block D3 के लिए बीपी और शुगर की दवाई लाएं। Urgent medicine pickup.',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: true,
      hasVoiceRecording: true,
      estimatedPay: 75,
      createdAt: '5 mins ago',
    ),

    // Active Requests for Green Valley Apartments
    WorkOrderModel(
      id: 'wo_gv_G2',
      requestId: 'REQ-2026-113',
      apartmentId: 'apt_green_valley',
      apartmentName: 'Green Valley Apartments',
      blockName: 'Ground Floor',
      houseId: 'house_gv_G2',
      doorNumber: 'G2',
      ownerId: 'user_owner_g2',
      ownerName: 'Anitha Sundar',
      originalText: 'தயவுசெய்து ஆவின் பால் 2 பாக்கெட் மற்றும் காய்கறி வாங்கி வரவும்.',
      originalLanguage: 'Tamil',
      translatedText: 'कृपया आविंन दूध के 2 पैकेट और सब्ज़ी ले आएं।',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: false,
      hasVoiceRecording: true,
      estimatedPay: 45,
      createdAt: '12 mins ago',
    ),

    // 12 Completed Work Orders for Paginated "Work Done" History
    WorkOrderModel(
      id: 'wo_done_12',
      requestId: 'REQ-2026-112',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'A Block',
      houseId: 'house_dm_A3',
      doorNumber: 'A3',
      ownerId: 'user_owner_a3',
      ownerName: 'Meenakshi K',
      originalText: 'Ironing shop parcel pickup — 15 clothes from Sri Sai Laundry to A Block A3.',
      originalLanguage: 'Tamil',
      translatedText: 'श्री साईं लॉन्ड्री से 15 प्रेस किए हुए कपड़े लेकर A Block A3 में पहुंचाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 50,
      finalPay: 55,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 1320,
      createdAt: 'Today, 09:10 AM',
      completedAt: 'Today, 09:32 AM',
      completionRemarks: 'Picked up all 15 ironed clothes cleanly.',
    ),
    WorkOrderModel(
      id: 'wo_done_11',
      requestId: 'REQ-2026-111',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'D Block',
      houseId: 'house_dm_D4',
      doorNumber: 'D4',
      ownerId: 'user_owner_d4',
      ownerName: 'Geetha Krishnan',
      originalText: 'Deliver 2 Amazon boxes from main security gate to D Block D4.',
      originalLanguage: 'English',
      translatedText: 'सिक्योरिटी गेट से 2 अमेज़न पार्सल लेकर दरवाजा D4 पर पहुंचाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 30,
      finalPay: 30,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 480,
      createdAt: 'Today, 08:30 AM',
      completedAt: 'Today, 08:38 AM',
      completionRemarks: 'Delivered to D4.',
    ),
    WorkOrderModel(
      id: 'wo_done_10',
      requestId: 'REQ-2026-110',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'A Block',
      houseId: 'house_dm_A1',
      doorNumber: 'A1',
      ownerId: 'user_owner_a1',
      ownerName: 'Subramanian V',
      originalText: 'Morning newspaper, milk packets, and fresh coriander from corner market.',
      originalLanguage: 'Tamil',
      translatedText: 'सुबह का अखबार, दूध के पैकेट और ताज़ा धनिया पास के बाज़ार से लाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 35,
      finalPay: 35,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 780,
      createdAt: 'Yesterday, 07:15 AM',
      completedAt: 'Yesterday, 07:28 AM',
    ),
    WorkOrderModel(
      id: 'wo_done_09',
      requestId: 'REQ-2026-109',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'B Block',
      houseId: 'house_dm_B2',
      doorNumber: 'B2',
      ownerId: 'user_owner_b2',
      ownerName: 'Deepak Nair',
      originalText: 'Buy 10kg Ponni rice bag and 1L oil from Nilgiris supermarket.',
      originalLanguage: 'Malayalam',
      translatedText: 'नीलगिरि सुपरमार्केट से 10 किलो चावल की बोरी और 1 लीटर तेल लाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 80,
      finalPay: 85,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 2100,
      createdAt: 'Yesterday, 11:00 AM',
      completedAt: 'Yesterday, 11:35 AM',
    ),
    WorkOrderModel(
      id: 'wo_done_08',
      requestId: 'REQ-2026-108',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'C Block',
      houseId: 'house_dm_C2',
      doorNumber: 'C2',
      ownerId: 'user_owner_c2',
      ownerName: 'Priya Menon',
      originalText: 'Assist with moving old wooden bookshelf to store room.',
      originalLanguage: 'English',
      translatedText: 'पुरानी लकड़ी की बुकशेल्फ़ को स्टोर रूम में शिफ्ट करने में मदद करें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 60,
      finalPay: 60,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 1200,
      createdAt: 'Yesterday, 04:00 PM',
      completedAt: 'Yesterday, 04:20 PM',
    ),
    WorkOrderModel(
      id: 'wo_done_07',
      requestId: 'REQ-2026-107',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'D Block',
      houseId: 'house_dm_D1',
      doorNumber: 'D1',
      ownerId: 'user_owner_d1',
      ownerName: 'Venkatesh Iyer',
      originalText: 'Drop dry-cleaning suits at FabCare Dry Cleaners 1.2 km away.',
      originalLanguage: 'Tamil',
      translatedText: '1.2 किमी दूर फैबकेयर ड्राई क्लीनर्स में सूट देकर रसीद ले आएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 55,
      finalPay: 55,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 1500,
      createdAt: '2 days ago',
      completedAt: '2 days ago',
    ),
    WorkOrderModel(
      id: 'wo_done_06',
      requestId: 'REQ-2026-106',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'D Block',
      houseId: 'house_dm_D2',
      doorNumber: 'D2',
      ownerId: 'user_owner_d2',
      ownerName: 'Bala Murugan',
      originalText: 'Bring 2kg apples, bananas, and pomegranates from fruit shop.',
      originalLanguage: 'Tamil',
      translatedText: 'फल की दुकान से 2 किलो सेब, केले और अनार खरीदकर D2 में लाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 45,
      finalPay: 50,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 1380,
      createdAt: '2 days ago',
      completedAt: '2 days ago',
    ),
    WorkOrderModel(
      id: 'wo_done_05',
      requestId: 'REQ-2026-105',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'E Block',
      houseId: 'house_dm_E1',
      doorNumber: 'E1',
      ownerId: 'user_owner_e1',
      ownerName: 'Harish Kumar',
      originalText: 'Accompany senior citizen for evening walk inside park for 30 minutes.',
      originalLanguage: 'English',
      translatedText: 'बुजुर्ग निवासी को पार्क में 30 मिनट शाम की सैर कराने में साथ दें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 65,
      finalPay: 65,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 1800,
      createdAt: '3 days ago',
      completedAt: '3 days ago',
    ),
    WorkOrderModel(
      id: 'wo_done_04',
      requestId: 'REQ-2026-104B',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'E Block',
      houseId: 'house_dm_E2',
      doorNumber: 'E2',
      ownerId: 'user_owner_e2',
      ownerName: 'Kavitha Hegde',
      originalText: 'Replace empty LPG gas cylinder from balcony with full cylinder.',
      originalLanguage: 'Kannada',
      translatedText: 'खाली गैस सिलेंडर हटाकर भरा हुआ एलपीजी सिलेंडर किचन में लगाएं।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 45,
      finalPay: 45,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 900,
      createdAt: '3 days ago',
      completedAt: '3 days ago',
    ),
    WorkOrderModel(
      id: 'wo_done_03',
      requestId: 'REQ-2026-103B',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'E Block',
      houseId: 'house_dm_E3',
      doorNumber: 'E3',
      ownerId: 'user_owner_e3',
      ownerName: 'Nandini P',
      originalText: 'Buy medicines from MedPlus Pharmacy and bread loaf.',
      originalLanguage: 'Telugu',
      translatedText: 'मेडप्लस फार्मेसी से दवाई और ब्रेड का पैकेट लेकर E3 पर दें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 40,
      finalPay: 40,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 1020,
      createdAt: '4 days ago',
      completedAt: '4 days ago',
    ),
    WorkOrderModel(
      id: 'wo_done_02',
      requestId: 'REQ-2026-102B',
      apartmentId: 'apt_doshi_manor',
      apartmentName: 'Doshi Manor',
      blockName: 'E Block',
      houseId: 'house_dm_E4',
      doorNumber: 'E4',
      ownerId: 'user_owner_e4',
      ownerName: 'Arunachalam M',
      originalText: 'Carry 3 travel suitcases from E Block E4 down to waiting cab.',
      originalLanguage: 'Tamil',
      translatedText: 'E Block E4 से 3 भारी सूटकेस नीचे टैक्सी तक पहुंचाने में मदद करें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 50,
      finalPay: 50,
      assignedBaiyaId: 'user_baiya_doshi_1',
      assignedBaiyaName: 'Ramesh Kumar (Doshi Manor Baiya)',
      elapsedSeconds: 660,
      createdAt: '4 days ago',
      completedAt: '4 days ago',
    ),
    WorkOrderModel(
      id: 'wo_done_01',
      requestId: 'REQ-2026-101B',
      apartmentId: 'apt_green_valley',
      apartmentName: 'Green Valley Apartments',
      blockName: 'Ground Floor',
      houseId: 'house_gv_G4',
      doorNumber: 'G4',
      ownerId: 'user_owner_g4',
      ownerName: 'Kavitha Hegde',
      originalText: 'Clean and arrange 12 flower pots on balcony.',
      originalLanguage: 'Kannada',
      translatedText: 'बालकनी में रखे 12 गमलों को व्यवस्थित करें और सफाई करें।',
      targetLanguage: 'Hindi',
      status: 'completed',
      isUrgent: false,
      estimatedPay: 70,
      finalPay: 75,
      assignedBaiyaId: 'user_baiya_1',
      assignedBaiyaName: 'Suresh Yadav (Green Valley Baiya)',
      elapsedSeconds: 2400,
      createdAt: '5 days ago',
      completedAt: '5 days ago',
    ),
  ];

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

  ApartmentModel getApartmentById(String apartmentId) {
    return _apartments.firstWhere(
      (a) => a.id == apartmentId,
      orElse: () => _apartments.first,
    );
  }

  List<HouseUnitModel> getHousesForApartment(String apartmentId) {
    final list =
        _houses.where((h) => h.apartmentId == apartmentId).toList();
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

  /// Requirement 1: Option in Admin for adding Apartments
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
      address: address.trim().isEmpty ? 'Chennai' : address.trim(),
      isActive: true,
    );

    _apartments = [..._apartments, newApt];
    _apartmentsCtrl.add(_apartments);

    try {
      await _db.collection('apartments').doc(newApt.id).set(newApt.toMap());
    } catch (_) {}

    return newApt;
  }

  /// Requirement 3 & 4: Configure Door Grid / Layout by Admin:
  /// (Apartment Name, Block Name, Door Number(s))
  Future<int> addBlockDoorsToApartment({
    required String apartmentId,
    required String blockName,
    required List<String> doorNumbers,
    String? defaultOwnerName,
  }) async {
    final apt = getApartmentById(apartmentId);
    final cleanBlock = blockName.trim();
    if (cleanBlock.isEmpty || doorNumbers.isEmpty) return 0;

    // Determine floorOrder for this block in this apartment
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
      final cleanDoor = rawDoor.trim().toUpperCase();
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
        apartmentName: apt.name,
        floorName: cleanBlock,
        floorOrder: blockOrder,
        doorNumber: cleanDoor,
        ownerName: defaultOwnerName?.trim().isNotEmpty == true
            ? defaultOwnerName!.trim()
            : 'Resident ($cleanDoor)',
        currentStatus: 'grey',
        pendingRequestsCount: 0,
      );

      _houses = [..._houses, newHouse];
      addedCount++;

      try {
        await _db.collection('houses').doc(newHouse.id).set(newHouse.toMap());
      } catch (_) {}
    }

    if (addedCount > 0) {
      _housesCtrl.add(_houses);
    }
    return addedCount;
  }

  Future<void> deleteDoorUnit(String houseId) async {
    _houses = _houses.where((h) => h.id != houseId).toList();
    _housesCtrl.add(_houses);
    try {
      await _db.collection('houses').doc(houseId).delete();
    } catch (_) {}
  }

  Future<void> deleteBlockFromApartment(
    String apartmentId,
    String blockName,
  ) async {
    _houses = _houses
        .where((h) => !(h.apartmentId == apartmentId && h.floorName == blockName))
        .toList();
    _housesCtrl.add(_houses);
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

  /// Requirement 2: Adding Baiya and Owner against the Apartment (and Block + Door for Owner)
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
    final existingIdx =
        _accounts.indexWhere((a) => a.email.toLowerCase() == cleanEmail);

    final uid = existingIdx >= 0
        ? _accounts[existingIdx].uid
        : 'user_${role}_${DateTime.now().millisecondsSinceEpoch}';

    String? assignedDoor;
    String? assignedBlock;
    String? assignedHouseId;

    if (role == 'house_owner') {
      assignedDoor = (doorNumber ?? 'A1').trim().toUpperCase();
      final matchingHouse = _houses
          .where((h) =>
              h.apartmentId == apartmentId &&
              h.doorNumber.toUpperCase() == assignedDoor)
          .toList();
      if (matchingHouse.isNotEmpty) {
        assignedHouseId = matchingHouse.first.id;
        assignedBlock = matchingHouse.first.floorName;
      } else {
        assignedBlock = (blockName?.trim().isNotEmpty == true)
            ? blockName!.trim()
            : 'A Block';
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
        assignedHouseId = createdHouse.id;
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
      apartmentName: apt.name,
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

    if (role == 'house_owner' && assignedDoor != null) {
      _houses = _houses.map((h) {
        if (h.apartmentId == apartmentId &&
            h.doorNumber.toUpperCase() == assignedDoor) {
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

  HouseUnitModel getHouseByDoor(String doorNumber, {String? apartmentId}) {
    final cleanDoor = doorNumber.toUpperCase();
    if (apartmentId != null && apartmentId.isNotEmpty) {
      final match = _houses
          .where((h) =>
              h.apartmentId == apartmentId &&
              h.doorNumber.toUpperCase() == cleanDoor)
          .toList();
      if (match.isNotEmpty) return match.first;
    }
    return _houses.firstWhere(
      (h) => h.doorNumber.toUpperCase() == cleanDoor,
      orElse: () => _houses.first,
    );
  }

  List<WorkOrderModel> getOrdersForDoor(
    String doorNumber, {
    String? apartmentId,
  }) {
    final cleanDoor = doorNumber.toUpperCase();
    return _workOrders.where((o) {
      final doorMatch = o.doorNumber.toUpperCase() == cleanDoor;
      if (apartmentId != null && apartmentId.isNotEmpty) {
        return doorMatch && o.apartmentId == apartmentId;
      }
      return doorMatch;
    }).toList();
  }

  void _recalculateDoorStatus(String doorNumber, {String? apartmentId}) {
    final doorOrders =
        getOrdersForDoor(doorNumber, apartmentId: apartmentId);
    final activeOrders = doorOrders
        .where((o) =>
            o.status == 'new' ||
            o.status == 'in_progress' ||
            o.status == 'paused')
        .toList();

    String newColor = 'grey';
    if (activeOrders
        .any((o) => o.status == 'in_progress' || o.status == 'paused')) {
      newColor = 'blue';
    } else if (activeOrders.any((o) => o.isUrgent)) {
      newColor = 'red';
    } else if (activeOrders.any((o) => o.status == 'new')) {
      newColor = 'orange';
    } else if (doorOrders.any((o) => o.status == 'completed')) {
      newColor = 'green';
    }

    _houses = _houses.map((h) {
      final matchesApt =
          apartmentId == null || h.apartmentId == apartmentId;
      if (matchesApt &&
          h.doorNumber.toUpperCase() == doorNumber.toUpperCase()) {
        return h.copyWith(
          currentStatus: newColor,
          pendingRequestsCount: activeOrders.length,
        );
      }
      return h;
    }).toList();
    _housesCtrl.add(_houses);
  }

  Future<void> startWorkOrder({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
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
    _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
  }

  Future<void> pauseWorkOrder({
    required String orderId,
    required String doorNumber,
    required int elapsedSeconds,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
        return o.copyWith(
          status: 'paused',
          elapsedSeconds: elapsedSeconds,
        );
      }
      return o;
    }).toList();
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
  }

  Future<void> continueWorkOrder({
    required String orderId,
    required String doorNumber,
    required String baiyaId,
    required String baiyaName,
    String? apartmentId,
  }) async {
    String? resolvedAptId = apartmentId;
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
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
    _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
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
    final durationMins = (elapsedSeconds / 60).ceil().clamp(5, 180);
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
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
    _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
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
    _workOrders = _workOrders.map((o) {
      if (o.id == orderId) {
        resolvedAptId ??= o.apartmentId;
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
    _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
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
    _recalculateDoorStatus(doorNumber, apartmentId: resolvedAptId);
    return true;
  }

  Future<void> updateDoorAndOrderStatus({
    required String doorNumber,
    required String newGridColor,
    String? apartmentId,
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

    final doorOrders =
        getOrdersForDoor(doorNumber, apartmentId: apartmentId);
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
      final house = getHouseByDoor(doorNumber, apartmentId: apartmentId);
      final newOrder = WorkOrderModel(
        id: 'wo_${doorNumber}_${DateTime.now().millisecondsSinceEpoch}',
        requestId: 'REQ-2026-${200 + _workOrders.length + 1}',
        apartmentId: house.apartmentId,
        apartmentName: house.apartmentName,
        blockName: house.floorName,
        houseId: house.id,
        doorNumber: doorNumber,
        ownerId: 'owner_$doorNumber',
        ownerName: house.ownerName ?? 'Resident ($doorNumber)',
        originalText:
            'House Owner service request for ${house.apartmentName} · ${house.floorName} · Door [$doorNumber]',
        originalLanguage: 'English',
        translatedText:
            '${house.apartmentName} (${house.floorName}) दरवाजा [$doorNumber] के लिए सेवा अनुरोध।',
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
    _recalculateDoorStatus(doorNumber, apartmentId: apartmentId);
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
    final docId = 'wo_${DateTime.now().millisecondsSinceEpoch}';
    final reqNum = 200 + _workOrders.length + 1;
    final house = getHouseByDoor(doorNumber, apartmentId: apartmentId);
    final resolvedAptName = apartmentName ?? house.apartmentName;
    final resolvedBlock = blockName ?? house.floorName;
    final cleanText = text.trim().isEmpty
        ? 'Voice service request from $resolvedAptName · $resolvedBlock · Door [$doorNumber]'
        : text.trim();

    final newOrder = WorkOrderModel(
      id: docId,
      requestId: 'REQ-2026-$reqNum',
      apartmentId: apartmentId,
      apartmentName: resolvedAptName,
      blockName: resolvedBlock,
      houseId: houseId,
      doorNumber: doorNumber,
      ownerId: ownerId,
      ownerName: ownerName,
      originalText: cleanText,
      originalLanguage: originalLanguage,
      translatedText:
          '$resolvedAptName ($resolvedBlock · [$doorNumber] - $ownerName): "$cleanText" — कृपया सहायता प्रदान करें।',
      targetLanguage: 'Hindi',
      status: 'new',
      isUrgent: isUrgent,
      hasVoiceRecording: hasVoiceRecording,
      estimatedPay: isUrgent ? 65 : 45,
      createdAt: 'Just now',
    );

    _workOrders = [newOrder, ..._workOrders];
    _ordersCtrl.add(_workOrders);
    _recalculateDoorStatus(doorNumber, apartmentId: apartmentId);

    try {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await _db.collection('work_orders').doc(docId).set({
        'id': docId,
        'requestId': newOrder.requestId,
        'apartmentId': apartmentId,
        'apartmentName': resolvedAptName,
        'floorName': resolvedBlock,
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
