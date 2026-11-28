export const ARCHITECTURE_OVERVIEW = {
  folderStructure: `lib/
├── main.dart                          # Single mobile app entry, Firebase init & Riverpod ProviderScope
├── core/
│   ├── router/app_router.dart         # GoRouter role-based redirection (Baiya / HouseOwner / Admin)
│   ├── theme/app_theme.dart           # Material Design 3 high-contrast theme & large elderly typography
│   └── services/
│       ├── gps_work_tracker.dart      # Active-session-only GPS distance tracker (Geolocator)
│       └── voice_recorder_service.dart# Audio recorder & WAV playback controller
├── data/
│   ├── models/
│   │   ├── work_order_model.dart      # WorkOrder, AIWorkAssessment, PricingBreakdown
│   │   ├── house_unit_model.dart      # HouseUnit with 5-color status enum (grey/orange/blue/green/red)
│   │   └── pricing_rule_model.dart    # Versioned dynamic pricing & platform fee config
│   └── repositories/
│       ├── firestore_repository.dart  # Real-time streams for apartments, houses, work_orders, bills
│       └── ai_pricing_repository.dart # Calls Cloud Functions / backend for Gemini STT, Assessment & TTS
└── features/
    ├── auth/
    │   └── login_screen.dart          # Firebase Auth & Role Dispatcher
    ├── baiya/
    │   ├── baiya_grid_dashboard.dart  # Visual Floor x Door-Number Grid ([G1..G4], [F1..F4], [S1..S4], [T1..T4])
    │   ├── house_request_sheet.dart   # Multilingual original + translated audio playback, Accept/Reject/Start/Complete
    │   └── baiya_earnings_screen.dart # Monthly statement, service-wise counts & language preference
    ├── house_owner/
    │   ├── owner_simple_home.dart     # Ultra-simple elderly-friendly home: Record Request, Type Request, My Requests
    │   ├── voice_request_modal.dart   # Auto-language-detect microphone recorder with playback
    │   └── owner_billing_screen.dart  # Transparent Baiya service charge + Platform fee breakdown
    └── admin/
        ├── admin_dashboard.dart       # 10 KPI cards, work order verification & override controls
        ├── apartment_grid_admin.dart  # Multi-apartment, floor & door-number configurator + Baiya assignment
        ├── dynamic_pricing_screen.dart# Base, time, distance, effort, weight, complexity & platform fee rules
        └── settlements_reports.dart   # Baiya monthly payouts, Owner statements, PDF/CSV exports`,

  navigationFlow: `1. Authentication Gate (Firebase Auth + /users/{uid} role lookup)
   ├── Role == 'baiya'       ──► Baiya Module (Visual Apartment Door-Number Grid Dashboard)
   │                             ├── Tap House Box [G2 / T2 / S3] ──► House Request List & Work Order Detail
   │                             │   ├── Play Original Voice (Tamil/Telugu/Kannada) & Translated Voice (Hindi TTS)
   │                             │   ├── Accept / Reject (with reason)
   │                             │   ├── Start Work (Starts automatic timer + active-session GPS distance tracker)
   │                             │   └── Complete Work (Confirms actual parameters ──► Backend calculates Final Price)
   │                             ├── Work History Tab
   │                             ├── Monthly Earnings & Settlements Tab
   │                             └── Profile & Language Settings (Hindi, Tamil, English, Telugu, Kannada, Malayalam)
   │
   ├── Role == 'house_owner' ──► House Owner Module (Zero-Menu Elderly-Friendly Dashboard)
   │                             ├── Large "Record Voice Request" CTA (Auto language detection, no category forms)
   │                             ├── Large "Type Text Request" CTA
   │                             ├── "My Requests" Tracking List (Cancel before start, view estimated & final charge)
   │                             └── Monthly Service Billing Summary (Baiya Payment + Platform Fee separated)
   │
   └── Role == 'admin'       ──► Admin Operations & Financial Control Module
                                 ├── 10-Card Operational & Financial Summary Dashboard
                                 ├── Apartments, Floors & Door Numbers Configurator + Baiya Assignment
                                 ├── User Management (Register/Activate Baiyas & House Owners)
                                 ├── Work-Order Monitoring & Flagged Deviation Verification / Override
                                 ├── AI Dynamic Pricing Engine & Service Profile Configurator
                                 ├── Platform Fee Configuration (Fixed / Percentage / Subscription)
                                 ├── Baiya Monthly Settlements & House Owner Billing Statements
                                 └── 10 Filterable Reports with PDF Print & Excel/CSV Export`,

  flutterMainDart: `// lib/main.dart — Complete Production Flutter Material 3 Architecture for BAIYA
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ProviderScope(child: BaiyaApp()));
}

enum UserRole { baiya, houseOwner, admin }
enum GridStatus { grey, orange, blue, green, red }

class BaiyaApp extends ConsumerWidget {
  const BaiyaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'BAIYA - Apartment Helper Platform',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F172A),
        fontFamily: 'Plus Jakarta Sans',
      ),
      routerConfig: router,
    );
  }
}

// Visual Apartment Door-Number Grid Widget (Module 1 - Section 5.1 & 5.2)
class BaiyaApartmentGridScreen extends ConsumerWidget {
  final String apartmentId;
  const BaiyaApartmentGridScreen({super.key, required this.apartmentId});

  Color _statusColor(String status) {
    switch (status) {
      case 'orange': return const Color(0xFFD97706); // New request received
      case 'blue':   return const Color(0xFF2563EB); // Accepted / In progress
      case 'green':  return const Color(0xFF16A34A); // Completed
      case 'red':    return const Color(0xFFDC2626); // Urgent request
      default:       return const Color(0xFF64748B); // Grey: No pending request
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final housesStream = FirebaseFirestore.instance
        .collection('houses')
        .where('apartmentId', isEqualTo: apartmentId)
        .orderBy('floorOrder')
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: housesStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final status = data['currentStatus'] as String? ?? 'grey';
            final pending = data['pendingRequestsCount'] as int? ?? 0;
            return InkWell(
              onTap: () => context.push('/baiya/house/\${docs[index].id}'),
              borderRadius: BorderRadius.circular(16),
              child: Ink(
                decoration: BoxDecoration(
                  color: _statusColor(status).withOpacity(0.12),
                  border: Border.all(color: _statusColor(status), width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Text(
                        data['doorNumber'] ?? '',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _statusColor(status),
                        ),
                      ),
                    ),
                    if (pending > 0)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _statusColor(status),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '\$pending',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}`
};
