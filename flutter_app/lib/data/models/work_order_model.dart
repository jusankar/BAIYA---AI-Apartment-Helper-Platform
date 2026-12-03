class ApartmentModel {
  final String id;
  final String name;
  final String address;
  final bool isActive;
  final String? createdAt;

  const ApartmentModel({
    required this.id,
    required this.name,
    this.address = '',
    this.isActive = true,
    this.createdAt,
  });

  factory ApartmentModel.fromMap(Map<String, dynamic> map) {
    return ApartmentModel(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      isActive: map['isActive'] != false,
      createdAt: map['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'isActive': isActive,
      'createdAt': createdAt ?? DateTime.now().toUtc().toIso8601String(),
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
    this.apartmentName = '',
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
      uid: (map['uid'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      password: (map['password'] ?? '').toString(),
      role: (map['role'] ?? 'house_owner').toString(),
      preferredLanguage: (map['preferredLanguage'] ?? 'Hindi').toString(),
      apartmentId: (map['apartmentId'] ?? '').toString(),
      apartmentName: (map['apartmentName'] ?? '').toString(),
      blockName: (map['blockName'] ?? map['floorName'])?.toString(),
      houseId: map['houseId']?.toString(),
      doorNumber: map['doorNumber']?.toString(),
      isActive: map['isActive'] != false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      'preferredLanguage': preferredLanguage,
      'apartmentId': apartmentId,
      'apartmentName': apartmentName,
      if (blockName != null) 'blockName': blockName,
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
  /// Represents Block Name or Floor Name configured by Admin
  final String floorName;
  final int floorOrder;
  final String doorNumber;
  final String? ownerName;
  final String currentStatus; // 'grey' | 'orange' | 'blue' | 'green' | 'red'
  final int pendingRequestsCount;

  const HouseUnitModel({
    required this.id,
    required this.apartmentId,
    this.apartmentName = '',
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
      id: (map['id'] ?? '').toString(),
      apartmentId: (map['apartmentId'] ?? '').toString(),
      apartmentName: (map['apartmentName'] ?? '').toString(),
      floorName: (map['floorName'] ?? map['blockName'] ?? '').toString(),
      floorOrder: ((map['floorOrder'] ?? 0) as num).toInt(),
      doorNumber: (map['doorNumber'] ?? '').toString(),
      ownerName: map['ownerName']?.toString(),
      currentStatus: (map['currentStatus'] ?? 'grey').toString(),
      pendingRequestsCount: ((map['pendingRequestsCount'] ?? 0) as num).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'apartmentId': apartmentId,
      'apartmentName': apartmentName,
      'floorName': floorName,
      'blockName': floorName,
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
    this.apartmentName = '',
    this.blockName = '',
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
    required this.createdAt,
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
    String? originalText,
    String? originalLanguage,
    String? translatedText,
    String? targetLanguage,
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
      originalText: originalText ?? this.originalText,
      originalLanguage: originalLanguage ?? this.originalLanguage,
      translatedText: translatedText ?? this.translatedText,
      targetLanguage: targetLanguage ?? this.targetLanguage,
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
      id: (map['id'] ?? '').toString(),
      requestId: (map['requestId'] ?? '').toString(),
      apartmentId: (map['apartmentId'] ?? '').toString(),
      apartmentName: (map['apartmentName'] ?? '').toString(),
      blockName: (map['blockName'] ?? map['floorName'] ?? '').toString(),
      houseId: (map['houseId'] ?? '').toString(),
      doorNumber: (map['doorNumber'] ?? '').toString(),
      ownerId: (map['ownerId'] ?? '').toString(),
      ownerName: (map['ownerName'] ?? '').toString(),
      originalText: (map['originalText'] ?? '').toString(),
      originalLanguage: (map['originalLanguage'] ?? 'Tamil').toString(),
      translatedText: (map['translatedText'] ?? '').toString(),
      targetLanguage: (map['targetLanguage'] ?? 'Hindi').toString(),
      status: (map['status'] ?? 'new').toString(),
      isUrgent: map['isUrgent'] == true,
      hasVoiceRecording: map['hasVoiceRecording'] != false,
      estimatedPay: ((map['estimatedPay'] ?? 45) as num).toInt(),
      finalPay: map['finalPay'] != null ? (map['finalPay'] as num).toInt() : null,
      platformFee: ((map['platformFee'] ?? 5) as num).toInt(),
      createdAt: (map['createdAt'] ?? '').toString(),
      completedAt: map['completedAt']?.toString(),
      assignedBaiyaId: map['assignedBaiyaId']?.toString(),
      assignedBaiyaName: map['assignedBaiyaName']?.toString(),
      rejectedByBaiyaId: map['rejectedByBaiyaId']?.toString(),
      rejectedByBaiyaName: map['rejectedByBaiyaName']?.toString(),
      rejectionReason: map['rejectionReason']?.toString(),
      isAvailableForOtherBaiya: map['isAvailableForOtherBaiya'] == true,
      elapsedSeconds: ((map['elapsedSeconds'] ?? 0) as num).toInt(),
      completionRemarks: map['completionRemarks']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'requestId': requestId,
      'apartmentId': apartmentId,
      'apartmentName': apartmentName,
      'blockName': blockName,
      'floorName': blockName,
      'houseId': houseId,
      'doorNumber': doorNumber,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'originalText': originalText,
      'originalLanguage': originalLanguage,
      'translatedText': translatedText,
      'targetLanguage': targetLanguage,
      'status': status,
      'isUrgent': isUrgent,
      'hasVoiceRecording': hasVoiceRecording,
      'estimatedPay': estimatedPay,
      if (finalPay != null) 'finalPay': finalPay,
      'platformFee': platformFee,
      'createdAt': createdAt,
      if (completedAt != null) 'completedAt': completedAt,
      if (assignedBaiyaId != null) 'assignedBaiyaId': assignedBaiyaId,
      if (assignedBaiyaName != null) 'assignedBaiyaName': assignedBaiyaName,
      if (rejectedByBaiyaId != null) 'rejectedByBaiyaId': rejectedByBaiyaId,
      if (rejectedByBaiyaName != null) 'rejectedByBaiyaName': rejectedByBaiyaName,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      'isAvailableForOtherBaiya': isAvailableForOtherBaiya,
      'elapsedSeconds': elapsedSeconds,
      if (completionRemarks != null) 'completionRemarks': completionRemarks,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }
}
