class AppUserModel {
  final String uid;
  final String name;
  final String role; // 'baiya' | 'house_owner' | 'admin'
  final String preferredLanguage;
  final String apartmentId;
  final String? houseId;
  final String? doorNumber;
  final bool isActive;

  const AppUserModel({
    required this.uid,
    required this.name,
    required this.role,
    required this.preferredLanguage,
    required this.apartmentId,
    this.houseId,
    this.doorNumber,
    this.isActive = true,
  });

  factory AppUserModel.fromMap(Map<String, dynamic> map) {
    return AppUserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      role: map['role'] ?? 'house_owner',
      preferredLanguage: map['preferredLanguage'] ?? 'Hindi',
      apartmentId: map['apartmentId'] ?? 'apt_green_valley',
      houseId: map['houseId'],
      doorNumber: map['doorNumber'],
      isActive: map['isActive'] ?? true,
    );
  }
}

class HouseUnitModel {
  final String id;
  final String apartmentId;
  final String floorName;
  final int floorOrder;
  final String doorNumber;
  final String? ownerName;
  final String currentStatus; // 'grey' | 'orange' | 'blue' | 'green' | 'red'
  final int pendingRequestsCount;

  const HouseUnitModel({
    required this.id,
    required this.apartmentId,
    required this.floorName,
    required this.floorOrder,
    required this.doorNumber,
    this.ownerName,
    required this.currentStatus,
    required this.pendingRequestsCount,
  });

  factory HouseUnitModel.fromMap(Map<String, dynamic> map) {
    return HouseUnitModel(
      id: map['id'] ?? '',
      apartmentId: map['apartmentId'] ?? '',
      floorName: map['floorName'] ?? 'Ground Floor',
      floorOrder: (map['floorOrder'] ?? 0) as int,
      doorNumber: map['doorNumber'] ?? 'G1',
      ownerName: map['ownerName'],
      currentStatus: map['currentStatus'] ?? 'grey',
      pendingRequestsCount: (map['pendingRequestsCount'] ?? 0) as int,
    );
  }
}

class WorkOrderModel {
  final String id;
  final String requestId;
  final String apartmentId;
  final String houseId;
  final String doorNumber;
  final String ownerId;
  final String ownerName;
  final String originalText;
  final String originalLanguage;
  final String translatedText;
  final String targetLanguage;
  final String status; // 'new' | 'accepted' | 'in_progress' | 'completed' | 'rejected' | 'cancelled'
  final bool isUrgent;
  final Map<String, dynamic>? aiAssessment;
  final Map<String, dynamic>? estimatedPricing;
  final Map<String, dynamic>? finalPricing;

  const WorkOrderModel({
    required this.id,
    required this.requestId,
    required this.apartmentId,
    required this.houseId,
    required this.doorNumber,
    required this.ownerId,
    required this.ownerName,
    required this.originalText,
    required this.originalLanguage,
    required this.translatedText,
    required this.targetLanguage,
    required this.status,
    required this.isUrgent,
    this.aiAssessment,
    this.estimatedPricing,
    this.finalPricing,
  });

  factory WorkOrderModel.fromMap(Map<String, dynamic> map) {
    return WorkOrderModel(
      id: map['id'] ?? '',
      requestId: map['requestId'] ?? '',
      apartmentId: map['apartmentId'] ?? '',
      houseId: map['houseId'] ?? '',
      doorNumber: map['doorNumber'] ?? '',
      ownerId: map['ownerId'] ?? '',
      ownerName: map['ownerName'] ?? 'Resident',
      originalText: map['originalText'] ?? '',
      originalLanguage: map['originalLanguage'] ?? 'Tamil',
      translatedText: map['translatedText'] ?? '',
      targetLanguage: map['targetLanguage'] ?? 'Hindi',
      status: map['status'] ?? 'new',
      isUrgent: map['isUrgent'] ?? false,
      aiAssessment: map['aiAssessment'] as Map<String, dynamic>?,
      estimatedPricing: map['estimatedPricing'] as Map<String, dynamic>?,
      finalPricing: map['finalPricing'] as Map<String, dynamic>?,
    );
  }
}
