class AppUserModel {
  final String uid;
  final String name;
  final String email;
  final String password;
  final String role; // 'baiya' | 'house_owner' | 'admin'
  final String preferredLanguage;
  final String apartmentId;
  final String? houseId;
  final String? doorNumber;
  final bool isActive;

  const AppUserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.password,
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
      email: map['email'] ?? '',
      password: map['password'] ?? '123456',
      role: map['role'] ?? 'house_owner',
      preferredLanguage: map['preferredLanguage'] ?? 'Hindi',
      apartmentId: map['apartmentId'] ?? 'apt_green_valley',
      houseId: map['houseId'],
      doorNumber: map['doorNumber'],
      isActive: map['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'preferredLanguage': preferredLanguage,
      'apartmentId': apartmentId,
      if (houseId != null) 'houseId': houseId,
      if (doorNumber != null) 'doorNumber': doorNumber,
      'isActive': isActive,
    };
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

  HouseUnitModel copyWith({
    String? ownerName,
    String? currentStatus,
    int? pendingRequestsCount,
  }) {
    return HouseUnitModel(
      id: id,
      apartmentId: apartmentId,
      floorName: floorName,
      floorOrder: floorOrder,
      doorNumber: doorNumber,
      ownerName: ownerName ?? this.ownerName,
      currentStatus: currentStatus ?? this.currentStatus,
      pendingRequestsCount: pendingRequestsCount ?? this.pendingRequestsCount,
    );
  }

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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'apartmentId': apartmentId,
      'floorName': floorName,
      'floorOrder': floorOrder,
      'doorNumber': doorNumber,
      if (ownerName != null) 'ownerName': ownerName,
      'currentStatus': currentStatus,
      'pendingRequestsCount': pendingRequestsCount,
    };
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
  final bool hasVoiceRecording;
  final int estimatedPay;
  final int? finalPay;
  final String createdAt;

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
    this.hasVoiceRecording = true,
    this.estimatedPay = 45,
    this.finalPay,
    this.createdAt = 'Just now',
  });

  WorkOrderModel copyWith({
    String? status,
    bool? isUrgent,
    int? finalPay,
  }) {
    return WorkOrderModel(
      id: id,
      requestId: requestId,
      apartmentId: apartmentId,
      houseId: houseId,
      doorNumber: doorNumber,
      ownerId: ownerId,
      ownerName: ownerName,
      originalText: originalText,
      originalLanguage: originalLanguage,
      translatedText: translatedText,
      targetLanguage: targetLanguage,
      status: status ?? this.status,
      isUrgent: isUrgent ?? this.isUrgent,
      hasVoiceRecording: hasVoiceRecording,
      estimatedPay: estimatedPay,
      finalPay: finalPay ?? this.finalPay,
      createdAt: createdAt,
    );
  }

  factory WorkOrderModel.fromMap(Map<String, dynamic> map) {
    return WorkOrderModel(
      id: map['id'] ?? '',
      requestId: map['requestId'] ?? '',
      apartmentId: map['apartmentId'] ?? 'apt_green_valley',
      houseId: map['houseId'] ?? '',
      doorNumber: map['doorNumber'] ?? 'G1',
      ownerId: map['ownerId'] ?? '',
      ownerName: map['ownerName'] ?? 'Resident',
      originalText: map['originalText'] ?? '',
      originalLanguage: map['originalLanguage'] ?? 'Tamil',
      translatedText: map['translatedText'] ?? '',
      targetLanguage: map['targetLanguage'] ?? 'Hindi',
      status: map['status'] ?? 'new',
      isUrgent: map['isUrgent'] ?? false,
      hasVoiceRecording: map['hasVoiceRecording'] ?? true,
      estimatedPay: (map['estimatedPay'] ?? 45) as int,
      finalPay: map['finalPay'] as int?,
      createdAt: map['createdAt'] ?? 'Today',
    );
  }
}
