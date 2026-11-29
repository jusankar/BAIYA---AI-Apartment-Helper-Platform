export type UserRole = 'baiya' | 'house_owner' | 'admin';

export type GridStatusColor = 'grey' | 'orange' | 'blue' | 'green' | 'red';

export type WorkOrderStatus =
  | 'new'
  | 'accepted'
  | 'in_progress'
  | 'completed'
  | 'rejected'
  | 'cancelled';

export type PhysicalEffortLevel = 'light' | 'medium' | 'heavy' | 'very_heavy';
export type ComplexityLevel = 'simple' | 'medium' | 'complex' | 'very_complex';

export type SupportedLanguage =
  | 'Tamil'
  | 'English'
  | 'Hindi'
  | 'Telugu'
  | 'Kannada'
  | 'Malayalam';

export interface AppUser {
  uid: string;
  name: string;
  email?: string;
  password?: string;
  phone?: string;
  role: UserRole;
  preferredLanguage: SupportedLanguage;
  apartmentId?: string;
  apartmentName?: string;
  houseId?: string;
  doorNumber?: string;
  floorName?: string;
  isActive: boolean;
  notificationEnabled?: boolean;
  createdAt?: string;
  updatedAt?: string;
}

export interface Apartment {
  id: string;
  name: string;
  address?: string;
  floorsCount: number;
  totalHouses: number;
  assignedBaiyaId?: string;
  assignedBaiyaName?: string;
  isActive: boolean;
  createdAt?: string;
  updatedAt?: string;
}

export interface HouseUnit {
  id: string;
  apartmentId: string;
  floorName: string;
  floorOrder: number;
  doorNumber: string;
  ownerId?: string;
  ownerName?: string;
  currentStatus: GridStatusColor;
  pendingRequestsCount: number;
  updatedAt?: string;
}

export interface AIWorkParameters {
  number_of_items: number;
  estimated_weight_kg: number;
  estimated_duration_minutes: number;
  estimated_distance_km: number;
  waiting_time_minutes: number;
  physical_effort: PhysicalEffortLevel;
  complexity: ComplexityLevel;
  special_conditions: string[];
}

export interface AIWorkAssessment {
  work_type: string;
  work_type_label: string;
  parameters: AIWorkParameters;
  confidence: number;
  missing_parameters: string[];
  requires_confirmation: boolean;
  reasoning_summary: string;
}

export interface PricingBreakdown {
  baseCharge: number;
  timeCharge: number;
  travelCharge: number;
  effortCharge: number;
  weightCharge: number;
  complexityCharge: number;
  specialConditionCharge: number;
  baiyaPayment: number;
  platformFee: number;
  totalHouseOwnerPayment: number;
  estimatedMin: number;
  estimatedMax: number;
  appliedParameters: string[];
  ruleVersion: number;
  deviationPercent?: number;
  requiresAdminVerification?: boolean;
}

export interface ActualMeasuredParameters {
  durationMinutes: number;
  waitingMinutes: number;
  distanceKm: number;
  weightKg: number;
  numberOfItems: number;
  physicalEffort: PhysicalEffortLevel;
  complexity: ComplexityLevel;
  specialConditions: string[];
  gpsUsed: boolean;
  unexpectedComplexityFlag?: boolean;
}

export interface WorkOrder {
  id: string;
  requestId: string;
  apartmentId: string;
  apartmentName?: string;
  houseId: string;
  doorNumber: string;
  floorName?: string;
  ownerId: string;
  ownerName?: string;
  assignedBaiyaId?: string;
  assignedBaiyaName?: string;
  originalText: string;
  originalLanguage?: string;
  translatedText?: string;
  targetLanguage?: string;
  hasVoiceRecording?: boolean;
  voiceBase64?: string;
  translatedVoiceBase64?: string;
  isUrgent?: boolean;
  status: WorkOrderStatus;
  rejectionReason?: string;
  completionRemarks?: string;
  unexpectedComplexityFlag?: boolean;
  unexpectedComplexityNote?: string;
  aiAssessment?: AIWorkAssessment;
  estimatedPricing?: PricingBreakdown;
  actualParameters?: ActualMeasuredParameters;
  finalPricing?: PricingBreakdown;
  pricingRuleVersion?: number;
  adminVerificationStatus?: 'not_required' | 'pending' | 'approved' | 'overridden';
  adminOverrideReason?: string;
  paymentStatus?: 'pending' | 'billed' | 'paid';
  receivedAt?: string;
  acceptedAt?: string;
  startedAt?: string;
  completedAt?: string;
  createdAt?: string;
  updatedAt?: string;
}

export interface WorkOrderHistoryEntry {
  id: string;
  workOrderId: string;
  apartmentId?: string;
  actorId: string;
  actorName?: string;
  actorRole?: string;
  action: string;
  previousStatus?: string;
  newStatus?: string;
  note?: string;
  createdAt: string;
}

export interface PricingRuleConfig {
  id: string;
  version: number;
  isActive?: boolean;
  baseCharge: number;
  timeRatePerMinute: number;
  waitingRatePerMinute: number;
  travelRatePerKm: number;
  weightRatePerKg: number;
  effortMultipliers: {
    light: number;
    medium: number;
    heavy: number;
    very_heavy: number;
  };
  complexityCharges: {
    simple: number;
    medium: number;
    complex: number;
    very_complex: number;
  };
  specialConditionCharges: {
    difficult_access: number;
    multiple_locations: number;
    additional_assistance: number;
    exceptional_conditions: number;
  };
  minimumPayment: number;
  maximumPayment: number;
  deviationThresholdPercent: number;
  roundingRule: 'nearest_1' | 'nearest_5' | 'nearest_10';
  serviceProfiles: Record<string, string[]>;
  platformFeeModel: 'fixed' | 'percentage' | 'subscription';
  platformFeeFixed: number;
  platformFeePercentage: number;
  monthlySubscriptionFee: number;
  updatedAt?: string;
  updatedBy?: string;
}

export interface BaiyaSettlement {
  id: string;
  baiyaId: string;
  baiyaName?: string;
  apartmentId: string;
  apartmentName?: string;
  monthKey: string;
  totalJobsCompleted: number;
  serviceWiseCounts?: Record<string, number>;
  totalEarnings: number;
  advances: number;
  amountPaid: number;
  netPayable: number;
  paymentStatus: 'pending' | 'paid';
  paymentDate?: string;
  transactionRef?: string;
  updatedAt?: string;
}

export interface OwnerBill {
  id: string;
  ownerId: string;
  ownerName?: string;
  apartmentId: string;
  apartmentName?: string;
  houseId?: string;
  doorNumber: string;
  monthKey: string;
  completedJobsCount: number;
  baiyaServicePayments: number;
  platformFees: number;
  totalPayable: number;
  amountPaid: number;
  outstandingAmount: number;
  paymentStatus: 'pending' | 'paid';
  paymentDate?: string;
  transactionRef?: string;
  updatedAt?: string;
}

export interface AppNotification {
  id: string;
  recipientRole: 'baiya' | 'house_owner' | 'admin' | 'all';
  recipientId?: string;
  apartmentId?: string;
  workOrderId?: string;
  title: string;
  message: string;
  type?: string;
  isRead: boolean;
  createdAt: string;
}
