import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Defines the target module for building separate APKs or running the unified app.
enum AppModuleType {
  all,
  baiya,
  owner,
  admin,
}

/// Global provider holding the active APK module flavor.
final activeAppModuleProvider = StateProvider<AppModuleType>((ref) {
  return AppModuleConfig.currentFlavor;
});

class AppModuleConfig {
  static AppModuleType _configuredFlavor = _resolveFromEnvironment();

  static AppModuleType _resolveFromEnvironment() {
    const envModule = String.fromEnvironment('APP_MODULE', defaultValue: 'all');
    switch (envModule.toLowerCase().trim()) {
      case 'baiya':
        return AppModuleType.baiya;
      case 'owner':
      case 'house_owner':
        return AppModuleType.owner;
      case 'admin':
        return AppModuleType.admin;
      default:
        return AppModuleType.all;
    }
  }

  static AppModuleType get currentFlavor => _configuredFlavor;

  static void setFlavor(AppModuleType flavor) {
    _configuredFlavor = flavor;
  }

  static AppModuleType fromRole(String? role) {
    switch (role) {
      case 'baiya':
        return AppModuleType.baiya;
      case 'house_owner':
        return AppModuleType.owner;
      case 'admin':
        return AppModuleType.admin;
      default:
        return _configuredFlavor == AppModuleType.all
            ? AppModuleType.baiya
            : _configuredFlavor;
    }
  }

  /// App launcher / header name for each module APK
  static String appName(AppModuleType module) {
    switch (module) {
      case AppModuleType.baiya:
        return 'Baiya';
      case AppModuleType.owner:
        return 'Owner';
      case AppModuleType.admin:
        return 'Admin';
      case AppModuleType.all:
        return 'Baiya Platform';
    }
  }

  /// Subtitle for login screen & header
  static String appSubtitle(AppModuleType module) {
    switch (module) {
      case AppModuleType.baiya:
        return 'Baiya Helper Workspace';
      case AppModuleType.owner:
        return 'Apartment Owner Workspace';
      case AppModuleType.admin:
        return 'Apartment Admin Console';
      case AppModuleType.all:
        return 'Apartment Helper, Owner & Admin Platform';
    }
  }

  /// Distinct primary brand color for each module:
  /// - Baiya: Deep Emerald Teal (#047857)
  /// - Owner: Royal Indigo Blue (#1D4ED8)
  /// - Admin: Deep Royal Purple (#5B21B6)
  static Color primaryColor(AppModuleType module) {
    switch (module) {
      case AppModuleType.baiya:
        return const Color(0xFF047857);
      case AppModuleType.owner:
        return const Color(0xFF1D4ED8);
      case AppModuleType.admin:
        return const Color(0xFF5B21B6);
      case AppModuleType.all:
        return const Color(0xFF047857);
    }
  }

  /// Secondary gradient / accent color for the module
  static Color accentColor(AppModuleType module) {
    switch (module) {
      case AppModuleType.baiya:
        return const Color(0xFF10B981);
      case AppModuleType.owner:
        return const Color(0xFF3B82F6);
      case AppModuleType.admin:
        return const Color(0xFF7C3AED);
      case AppModuleType.all:
        return const Color(0xFF10B981);
    }
  }

  /// Light tinted background surface for the module
  static Color softBackground(AppModuleType module) {
    switch (module) {
      case AppModuleType.baiya:
        return const Color(0xFFF0FDF4);
      case AppModuleType.owner:
        return const Color(0xFFEFF6FF);
      case AppModuleType.admin:
        return const Color(0xFFF5F3FF);
      case AppModuleType.all:
        return const Color(0xFFF8FAFC);
    }
  }

  /// Role badge icon inside the unified apartment thumbnail design
  static IconData badgeIcon(AppModuleType module) {
    switch (module) {
      case AppModuleType.baiya:
        return Icons.handyman_rounded;
      case AppModuleType.owner:
        return Icons.mic_rounded;
      case AppModuleType.admin:
        return Icons.shield_rounded;
      case AppModuleType.all:
        return Icons.verified_rounded;
    }
  }

  /// Short badge letter shown on the unified icon
  static String badgeLetter(AppModuleType module) {
    switch (module) {
      case AppModuleType.baiya:
        return 'B';
      case AppModuleType.owner:
        return 'O';
      case AppModuleType.admin:
        return 'A';
      case AppModuleType.all:
        return 'B';
    }
  }
}

/// Unified-theme App Thumbnail / Icon widget used across Baiya, Owner, and Admin
/// modules. All three icons share the exact same architectural apartment-tower
/// emblem design with a corner role badge, differentiated by each module's
/// signature color and role emblem.
class ModuleBrandIcon extends StatelessWidget {
  final AppModuleType module;
  final double size;

  const ModuleBrandIcon({
    super.key,
    required this.module,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppModuleConfig.primaryColor(module);
    final accent = AppModuleConfig.accentColor(module);
    final radius = size * 0.26;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, accent],
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.28),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Unified inner frame ring (same theme across all 3 modules)
          Container(
            width: size * 0.82,
            height: size * 0.82,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius * 0.78),
              border: Border.all(
                color: Colors.white.withOpacity(0.28),
                width: 1.5,
              ),
            ),
          ),
          // Central apartment tower icon (shared motif across all 3 APKs)
          Positioned(
            top: size * 0.16,
            left: size * 0.18,
            child: Icon(
              Icons.domain_rounded,
              color: Colors.white,
              size: size * 0.50,
            ),
          ),
          // Module-specific corner badge (Wrench for Baiya, Mic for Owner, Shield for Admin)
          Positioned(
            right: size * 0.10,
            bottom: size * 0.10,
            child: Container(
              width: size * 0.38,
              height: size * 0.38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Icon(
                AppModuleConfig.badgeIcon(module),
                color: primary,
                size: size * 0.23,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
