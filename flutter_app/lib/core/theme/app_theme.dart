import 'package:flutter/material.dart';
import '../config/app_module_config.dart';

class BaiyaAppTheme {
  // Section 5.2 Grid Status Colors (unchanged for Door Grid workflow)
  static const Color statusGrey = Color(0xFF64748B);   // No pending request
  static const Color statusOrange = Color(0xFFD97706); // New request received
  static const Color statusBlue = Color(0xFF2563EB);   // Accepted / In progress
  static const Color statusGreen = Color(0xFF16A34A);  // Work completed
  static const Color statusRed = Color(0xFFDC2626);    // Urgent request

  // Distinct Module Brand Colors
  static const Color baiyaBrandColor = Color(0xFF047857); // Emerald Teal
  static const Color ownerBrandColor = Color(0xFF1D4ED8); // Royal Indigo Blue
  static const Color adminBrandColor = Color(0xFF5B21B6); // Deep Royal Purple

  static ThemeData get lightTheme => themeForModule(AppModuleConfig.currentFlavor);

  static ThemeData themeForModule(AppModuleType module) {
    final primary = AppModuleConfig.primaryColor(module);
    final softBg = AppModuleConfig.softBackground(module);

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: softBg,
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: const Color(0xFF64748B),
        selectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 11.5,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(88, 48),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
