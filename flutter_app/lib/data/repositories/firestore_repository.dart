import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../firebase_options.dart';
import '../models/work_order_model.dart';

class BaiyaFirestoreRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
      );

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

  Stream<List<HouseUnitModel>> watchApartmentHouses(String apartmentId) {
    try {
      return _db
          .collection('houses')
          .where('apartmentId', isEqualTo: apartmentId)
          .snapshots()
          .map((snap) {
        if (snap.docs.isEmpty) return fallbackHouses;
        final list =
            snap.docs.map((d) => HouseUnitModel.fromMap(d.data())).toList();
        list.sort((a, b) {
          final floorCmp = a.floorOrder.compareTo(b.floorOrder);
          return floorCmp != 0 ? floorCmp : a.doorNumber.compareTo(b.doorNumber);
        });
        return list;
      }).handleError((_) => fallbackHouses);
    } catch (_) {
      return Stream.value(fallbackHouses);
    }
  }

  Future<void> submitHouseOwnerRequest({
    required String apartmentId,
    required String houseId,
    required String doorNumber,
    required String ownerId,
    required String ownerName,
    required String text,
    String? audioBase64,
  }) async {
    final docId = 'wo_${DateTime.now().millisecondsSinceEpoch}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _db.collection('work_orders').doc(docId).set({
      'id': docId,
      'requestId': 'REQ-${DateTime.now().millisecondsSinceEpoch}',
      'apartmentId': apartmentId,
      'houseId': houseId,
      'doorNumber': doorNumber,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'originalText': text,
      'originalLanguage': 'Tamil',
      'translatedText': text,
      'targetLanguage': 'Hindi',
      'status': 'new',
      'isUrgent': false,
      'createdAt': nowIso,
      'updatedAt': nowIso,
    });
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
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _db.collection('work_orders').doc(workOrderId).update({
      'status': 'completed',
      'completionRemarks': completionRemarks,
      'completedAt': nowIso,
      'updatedAt': nowIso,
    });
  }
}

final firestoreRepositoryProvider = Provider<BaiyaFirestoreRepository>(
  (ref) => BaiyaFirestoreRepository(),
);
