import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/work_order_model.dart';

class BaiyaFirestoreRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  Stream<List<HouseUnitModel>> watchApartmentHouses(String apartmentId) {
    return _db
        .collection('houses')
        .where('apartmentId', isEqualTo: apartmentId)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => HouseUnitModel.fromMap(d.data())).toList();
      list.sort((a, b) {
        final floorCmp = a.floorOrder.compareTo(b.floorOrder);
        return floorCmp != 0 ? floorCmp : a.doorNumber.compareTo(b.doorNumber);
      });
      return list;
    });
  }

  Stream<List<WorkOrderModel>> watchApartmentWorkOrders(String apartmentId) {
    return _db
        .collection('work_orders')
        .where('apartmentId', isEqualTo: apartmentId)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => WorkOrderModel.fromMap(d.data())).toList());
  }

  /// Calls secure Firebase Cloud Function for Gemini Speech-to-Text,
  /// Language Detection, Multilingual Translation, AI Structured Assessment & Estimated Pricing.
  Future<void> submitHouseOwnerRequest({
    required String apartmentId,
    required String houseId,
    required String doorNumber,
    required String ownerId,
    required String ownerName,
    required String text,
    String? audioBase64,
  }) async {
    final callable = _functions.httpsCallable('createWorkOrderWithGeminiAI');
    await callable.call({
      'apartmentId': apartmentId,
      'houseId': houseId,
      'doorNumber': doorNumber,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'text': text,
      'audioBase64': audioBase64,
    });
  }

  /// Calls secure Firebase Cloud Function to complete work & compute deterministic Final Pricing
  Future<void> completeWorkOrder({
    required String workOrderId,
    required int durationMinutes,
    required double distanceKm,
    required double weightKg,
    required String physicalEffort,
    required bool unexpectedComplexityFlag,
    required String completionRemarks,
  }) async {
    final callable = _functions.httpsCallable('completeWorkOrderAndCalculatePrice');
    await callable.call({
      'workOrderId': workOrderId,
      'durationMinutes': durationMinutes,
      'distanceKm': distanceKm,
      'weightKg': weightKg,
      'physicalEffort': physicalEffort,
      'unexpectedComplexityFlag': unexpectedComplexityFlag,
      'completionRemarks': completionRemarks,
    });
  }
}

final firestoreRepositoryProvider = Provider<BaiyaFirestoreRepository>(
  (ref) => BaiyaFirestoreRepository(),
);
