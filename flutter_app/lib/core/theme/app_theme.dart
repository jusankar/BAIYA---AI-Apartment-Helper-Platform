import 'package:flutter/material.dart';

class BaiyaAppTheme {
  // Section 5.2 Grid Status Colors
  static const Color statusGrey = Color(0xFF64748B);   // No pending request
  static const Color statusOrange = Color(0xFFD97706); // New request received
  static const Color statusBlue = Color(0xFF2563EB);   // Accepted / In progress
  static const Color statusGreen = Color(0xFF16A34A);  // Work completed
  static const Color statusRed = Color(0xFFDC2626);    // Urgent request

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0F172A),
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        centerTitle: false,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
