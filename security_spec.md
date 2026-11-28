# BAIYA Security Specification (Phase 0: Payload-First Security TDD)

## 1. Data Invariants
1. **Authentication & Verification**: All database access requires an authenticated user (`request.auth != null`) with a verified email (`request.auth.token.email_verified == true`).
2. **Path Variable Hardening**: Every single-document ID (`userId`, `apartmentId`, `houseId`, `workOrderId`, `historyId`, `ruleId`, `settlementId`, `billId`, `notificationId`) must match `^[a-zA-Z0-9_\-]+$` and be `<= 128` characters.
3. **Role Validation**: User roles must strictly belong to `['baiya', 'house_owner', 'admin']`.
4. **String Volumetric Limits**: All string fields must enforce strict `.size()` upper bounds matching `firebase-blueprint.json` (`name <= 120`, `originalText <= 2000`, `doorNumber <= 20`).
5. **Financial Integrity**: Pricing rules (`baseCharge >= 0`, `minimumPayment >= 0`, `maximumPayment >= minimumPayment`) and settlements/bills must never allow negative totals or shadow keys.

## 2. The "Dirty Dozen" Payloads
1. **Unauthenticated Write (`work_orders`)**: Attempting to create a work order with `auth == null` -> `PERMISSION_DENIED`.
2. **Unverified Email Spoof (`users`)**: Attempting to write as `jusankar@gmail.com` with `email_verified: false` -> `PERMISSION_DENIED`.
3. **ID Poisoning (`houses`)**: Creating a house document with a 300-character or special-char ID `house$!@#` -> `PERMISSION_DENIED`.
4. **Shadow Field Injection (`users`)**: Adding `{ isSuperAdmin: true }` not in allowed keys -> `PERMISSION_DENIED`.
5. **Invalid Role Escalation (`users`)**: Setting `role: "root"` outside `['baiya', 'house_owner', 'admin']` -> `PERMISSION_DENIED`.
6. **Denial of Wallet Oversized Payload (`work_orders`)**: Submitting `originalText` with 10,000 characters (`> 2000`) -> `PERMISSION_DENIED`.
7. **Invalid Grid Status Color (`houses`)**: Updating `currentStatus: "purple"` outside `['grey', 'orange', 'blue', 'green', 'red']` -> `PERMISSION_DENIED`.
8. **Invalid WorkOrder Status (`work_orders`)**: Setting `status: "archived"` outside `['new', 'accepted', 'in_progress', 'completed', 'rejected', 'cancelled']` -> `PERMISSION_DENIED`.
9. **Negative Pricing Parameter (`pricing_rules`)**: Setting `baseCharge: -50` -> `PERMISSION_DENIED`.
10. **Invalid Platform Fee Model (`pricing_rules`)**: Setting `platformFeeModel: "crypto"` -> `PERMISSION_DENIED`.
11. **Missing Required Fields (`apartments`)**: Creating an apartment without `name` or `floorsCount` -> `PERMISSION_DENIED`.
12. **Type Poisoning on Update (`owner_bills`)**: Updating `totalPayable` to a string `"130"` instead of a number -> `PERMISSION_DENIED`.
