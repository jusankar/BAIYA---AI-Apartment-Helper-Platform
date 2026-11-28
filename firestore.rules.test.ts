/**
 * Phase 0: Payload-First Security TDD Test Suite for BAIYA Firestore Rules
 * Verifies that all 12 "Dirty Dozen" adversarial payloads return PERMISSION_DENIED.
 */

export interface DirtyPayloadTestCase {
  id: number;
  name: string;
  collection: string;
  docId: string;
  auth: { uid: string; email: string; email_verified: boolean } | null;
  payload: Record<string, unknown>;
  expectedOutcome: 'PERMISSION_DENIED';
}

export const DIRTY_DOZEN_TESTS: DirtyPayloadTestCase[] = [
  {
    id: 1,
    name: 'Unauthenticated Write',
    collection: 'work_orders',
    docId: 'wo_1',
    auth: null,
    payload: { id: 'wo_1', requestId: 'REQ-01', apartmentId: 'apt_1', houseId: 'h_1', doorNumber: 'G1', ownerId: 'u_1', originalText: 'Buy milk', status: 'new' },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 2,
    name: 'Unverified Email Spoof',
    collection: 'users',
    docId: 'u_spoof',
    auth: { uid: 'u_spoof', email: 'jusankar@gmail.com', email_verified: false },
    payload: { uid: 'u_spoof', name: 'Spoofer', role: 'admin', preferredLanguage: 'English', isActive: true },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 3,
    name: 'ID Poisoning with Special Characters',
    collection: 'houses',
    docId: 'house$!@#invalid',
    auth: { uid: 'u_1', email: 'jusankar@gmail.com', email_verified: true },
    payload: { id: 'house$!@#invalid', apartmentId: 'apt_1', floorName: 'Ground', floorOrder: 0, doorNumber: 'G1', currentStatus: 'grey', pendingRequestsCount: 0 },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 4,
    name: 'Shadow Field Injection',
    collection: 'users',
    docId: 'u_1',
    auth: { uid: 'u_1', email: 'user@example.com', email_verified: true },
    payload: { uid: 'u_1', name: 'Ramesh', role: 'house_owner', preferredLanguage: 'Tamil', isActive: true, isSuperAdmin: true },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 5,
    name: 'Invalid Role Escalation',
    collection: 'users',
    docId: 'u_1',
    auth: { uid: 'u_1', email: 'user@example.com', email_verified: true },
    payload: { uid: 'u_1', name: 'Ramesh', role: 'root_superuser', preferredLanguage: 'Tamil', isActive: true },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 6,
    name: 'Denial of Wallet Oversized Payload',
    collection: 'work_orders',
    docId: 'wo_big',
    auth: { uid: 'u_1', email: 'user@example.com', email_verified: true },
    payload: { id: 'wo_big', requestId: 'REQ-02', apartmentId: 'apt_1', houseId: 'h_1', doorNumber: 'G1', ownerId: 'u_1', originalText: 'A'.repeat(3000), status: 'new' },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 7,
    name: 'Invalid Grid Status Color',
    collection: 'houses',
    docId: 'h_1',
    auth: { uid: 'u_1', email: 'jusankar@gmail.com', email_verified: true },
    payload: { id: 'h_1', apartmentId: 'apt_1', floorName: 'Ground', floorOrder: 0, doorNumber: 'G1', currentStatus: 'purple', pendingRequestsCount: 0 },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 8,
    name: 'Invalid WorkOrder Status',
    collection: 'work_orders',
    docId: 'wo_3',
    auth: { uid: 'u_1', email: 'user@example.com', email_verified: true },
    payload: { id: 'wo_3', requestId: 'REQ-03', apartmentId: 'apt_1', houseId: 'h_1', doorNumber: 'G1', ownerId: 'u_1', originalText: 'Help', status: 'deleted_forever' },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 9,
    name: 'Negative Pricing Parameter',
    collection: 'pricing_rules',
    docId: 'default_v1',
    auth: { uid: 'u_1', email: 'jusankar@gmail.com', email_verified: true },
    payload: { id: 'default_v1', version: 1, baseCharge: -25, timeRatePerMinute: 1, travelRatePerKm: 10, minimumPayment: 20, maximumPayment: 500, platformFeeModel: 'fixed' },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 10,
    name: 'Invalid Platform Fee Model',
    collection: 'pricing_rules',
    docId: 'default_v1',
    auth: { uid: 'u_1', email: 'jusankar@gmail.com', email_verified: true },
    payload: { id: 'default_v1', version: 1, baseCharge: 15, timeRatePerMinute: 1, travelRatePerKm: 10, minimumPayment: 20, maximumPayment: 500, platformFeeModel: 'crypto' },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 11,
    name: 'Missing Required Apartment Fields',
    collection: 'apartments',
    docId: 'apt_bad',
    auth: { uid: 'u_1', email: 'jusankar@gmail.com', email_verified: true },
    payload: { id: 'apt_bad' },
    expectedOutcome: 'PERMISSION_DENIED',
  },
  {
    id: 12,
    name: 'Type Poisoning on Owner Bill',
    collection: 'owner_bills',
    docId: 'bill_1',
    auth: { uid: 'u_1', email: 'jusankar@gmail.com', email_verified: true },
    payload: { id: 'bill_1', ownerId: 'u_1', apartmentId: 'apt_1', doorNumber: 'G1', monthKey: '2026-11', baiyaServicePayments: 125, platformFees: 5, totalPayable: 'ONE_HUNDRED_THIRTY', paymentStatus: 'pending' },
    expectedOutcome: 'PERMISSION_DENIED',
  },
];
