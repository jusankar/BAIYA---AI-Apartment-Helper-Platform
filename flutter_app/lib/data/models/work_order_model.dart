class ApartmentModel {
  final String id;
  final String name;
  final String address;
  final bool isActive;

  const ApartmentModel({
    required this.id,
    required this.name,
    this.address = '',
    this.isActive = true,
  });

  factory ApartmentModel.fromMap(Map<String, dynamic> map) {
    return ApartmentModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      address: map['address'] ?? '',
      isActive: map['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'isActive': isActive,
    };
  }
}

class AppUserModel {
  final String uid;
  final String name;
  final String email;
  final String password;
  final String role; // 'baiya' | 'house_owner' | 'admin'
  final String preferredLanguage;
  final String apartmentId;
  final String apartmentName;
  final String? blockName;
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
    this.apartmentName = 'Doshi Manor',
    this.blockName,
    this.houseId,
    this.doorNumber,
    this.isActive = true,
  });

  AppUserModel copyWith({
    String? name,
    String? preferredLanguage,
    String? apartmentId,
    String? apartmentName,
    String? blockName,
    String? houseId,
    String? doorNumber,
    bool? isActive,
  }) {
    return AppUserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      password: password,
      role: role,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      apartmentId: apartmentId ?? this.apartmentId,
      apartmentName: apartmentName ?? this.apartmentName,
      blockName: blockName ?? this.blockName,
      houseId: houseId ?? this.houseId,
      doorNumber: doorNumber ?? this.doorNumber,
      isActive: isActive ?? this.isActive,
    );
  }

  factory AppUserModel.fromMap(Map<String, dynamic> map) {
    return AppUserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      password: map['password'] ?? '123456',
      role: map['role'] ?? 'house_owner',
      preferredLanguage: map['preferredLanguage'] ?? 'Hindi',
      apartmentId: map['apartmentId'] ?? 'apt_doshi_manor',
      apartmentName: map['apartmentName'] ?? 'Doshi Manor',
      blockName: map['blockName'] ?? map['floorName'],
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
      'apartmentName': apartmentName,
      if (blockName != null) 'floorName': blockName,
      if (houseId != null) 'houseId': houseId,
      if (doorNumber != null) 'doorNumber': doorNumber,
      'isActive': isActive,
    };
  }
}

class HouseUnitModel {
  final String id;
  final String apartmentId;
  final String apartmentName;
  /// Represents Block Name or Floor Name (e.g. 'A Block', 'B Block', 'Ground Floor')
  final String floorName;
  final int floorOrder;
  final String doorNumber;
  final String? ownerName;
  final String currentStatus; // 'grey' | 'orange' | 'blue' | 'green' | 'red'
  final int pendingRequestsCount;

  const HouseUnitModel({
    required this.id,
    required this.apartmentId,
    this.apartmentName = 'Doshi Manor',
    required this.floorName,
    required this.floorOrder,
    required this.doorNumber,
    this.ownerName,
    required this.currentStatus,
    required this.pendingRequestsCount,
  });

  String get blockName => floorName;

  HouseUnitModel copyWith({
    String? apartmentName,
    String? floorName,
    int? floorOrder,
    String? doorNumber,
    String? ownerName,
    String? currentStatus,
    int? pendingRequestsCount,
  }) {
    return HouseUnitModel(
      id: id,
      apartmentId: apartmentId,
      apartmentName: apartmentName ?? this.apartmentName,
      floorName: floorName ?? this.floorName,
      floorOrder: floorOrder ?? this.floorOrder,
      doorNumber: doorNumber ?? this.doorNumber,
      ownerName: ownerName ?? this.ownerName,
      currentStatus: currentStatus ?? this.currentStatus,
      pendingRequestsCount: pendingRequestsCount ?? this.pendingRequestsCount,
    );
  }

  factory HouseUnitModel.fromMap(Map<String, dynamic> map) {
    return HouseUnitModel(
      id: map['id'] ?? '',
      apartmentId: map['apartmentId'] ?? 'apt_doshi_manor',
      apartmentName: map['apartmentName'] ?? 'Doshi Manor',
      floorName: map['floorName'] ?? map['blockName'] ?? 'A Block',
      floorOrder: (map['floorOrder'] ?? 0) as int,
      doorNumber: map['doorNumber'] ?? 'A1',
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
  final String apartmentName;
  final String blockName;
  final String houseId;
  final String doorNumber;
  final String ownerId;
  final String ownerName;
  final String originalText;
  final String originalLanguage;
  final String translatedText;
  final String targetLanguage;
  /// 'new' | 'in_progress' | 'paused' | 'completed' | 'cancelled'
  final String status;
  final bool isUrgent;
  final bool hasVoiceRecording;
  final int estimatedPay;
  final int? finalPay;
  final int platformFee;
  final String createdAt;
  final String? completedAt;
  final String? assignedBaiyaId;
  final String? assignedBaiyaName;
  final String? rejectedByBaiyaId;
  final String? rejectedByBaiyaName;
  final String? rejectionReason;
  final bool isAvailableForOtherBaiya;
  final int elapsedSeconds;
  final String? completionRemarks;

  const WorkOrderModel({
    required this.id,
    required this.requestId,
    required this.apartmentId,
    this.apartmentName = 'Doshi Manor',
    this.blockName = 'A Block',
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
    this.platformFee = 5,
    this.createdAt = 'Just now',
    this.completedAt,
    this.assignedBaiyaId,
    this.assignedBaiyaName,
    this.rejectedByBaiyaId,
    this.rejectedByBaiyaName,
    this.rejectionReason,
    this.isAvailableForOtherBaiya = false,
    this.elapsedSeconds = 0,
    this.completionRemarks,
  });

  bool get canOwnerCancel => status == 'new';

  WorkOrderModel copyWith({
    String? status,
    bool? isUrgent,
    int? finalPay,
    String? completedAt,
    String? assignedBaiyaId,
    bool clearAssignedBaiya = false,
    String? assignedBaiyaName,
    String? rejectedByBaiyaId,
    String? rejectedByBaiyaName,
    String? rejectionReason,
    bool? isAvailableForOtherBaiya,
    int? elapsedSeconds,
    String? completionRemarks,
  }) {
    return WorkOrderModel(
      id: id,
      requestId: requestId,
      apartmentId: apartmentId,
      apartmentName: apartmentName,
      blockName: blockName,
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
      platformFee: platformFee,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
      assignedBaiyaId:
          clearAssignedBaiya ? null : (assignedBaiyaId ?? this.assignedBaiyaId),
      assignedBaiyaName: clearAssignedBaiya
          ? null
          : (assignedBaiyaName ?? this.assignedBaiyaName),
      rejectedByBaiyaId: rejectedByBaiyaId ?? this.rejectedByBaiyaId,
      rejectedByBaiyaName: rejectedByBaiyaName ?? this.rejectedByBaiyaName,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      isAvailableForOtherBaiya:
          isAvailableForOtherBaiya ?? this.isAvailableForOtherBaiya,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      completionRemarks: completionRemarks ?? this.completionRemarks,
    );
  }

  factory WorkOrderModel.fromMap(Map<String, dynamic> map) {
    return WorkOrderModel(
      id: map['id'] ?? '',
      requestId: map['requestId'] ?? '',
      apartmentId: map['apartmentId'] ?? 'apt_doshi_manor',
      apartmentName: map['apartmentName'] ?? 'Doshi Manor',
      blockName: map['blockName'] ?? map['floorName'] ?? 'A Block',
      houseId: map['houseId'] ?? '',
      doorNumber: map['doorNumber'] ?? 'A1',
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
      platformFee: (map['platformFee'] ?? 5) as int,
      createdAt: map['createdAt'] ?? 'Today',
      completedAt: map['completedAt'] as String?,
      assignedBaiyaId: map['assignedBaiyaId'] as String?,
      assignedBaiyaName: map['assignedBaiyaName'] as String?,
      rejectedByBaiyaId: map['rejectedByBaiyaId'] as String?,
      rejectedByBaiyaName: map['rejectedByBaiyaName'] as String?,
      rejectionReason: map['rejectionReason'] as String?,
      isAvailableForOtherBaiya: map['isAvailableForOtherBaiya'] ?? false,
      elapsedSeconds: (map['elapsedSeconds'] ?? 0) as int,
      completionRemarks: map['completionRemarks'] as String?,
    );
  }
}
