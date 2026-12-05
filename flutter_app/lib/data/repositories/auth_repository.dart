import 'dart:convert';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_module_config.dart';
import '../models/work_order_model.dart';
import 'firestore_repository.dart';

/// Holds the user session restored from persistent device storage at app launch
AppUserModel? _bootPersistedUser;

final loggedInUserProvider = StateProvider<AppUserModel?>(
  (ref) => _bootPersistedUser,
);

class AuthRepository {
  final Ref _ref;
  AuthRepository(this._ref);

  static String _sessionFileName() {
    final flavor = AppModuleConfig.currentFlavor.name;
    return 'baiya_saved_auth_session_$flavor.json';
  }

  static List<File> _candidateSessionFiles() {
    final fileName = _sessionFileName();
    final files = <File>[];
    try {
      // On Android, Directory.systemTemp is /data/user/0/<pkg>/cache,
      // and parent/files is /data/user/0/<pkg>/files (persistent internal storage).
      final parentDir = Directory.systemTemp.parent;
      final persistentFilesDir = Directory('${parentDir.path}/files');
      if (!persistentFilesDir.existsSync()) {
        persistentFilesDir.createSync(recursive: true);
      }
      files.add(File('${persistentFilesDir.path}/$fileName'));
    } catch (_) {}

    try {
      files.add(File('${Directory.systemTemp.path}/$fileName'));
    } catch (_) {}

    return files;
  }

  /// Called in `main()` before `runApp()` so the user stays logged in
  /// across app closes and phone restarts without seeing the login screen again.
  static Future<AppUserModel?> restorePersistedSessionOnLaunch() async {
    try {
      for (final file in _candidateSessionFiles()) {
        if (await file.exists()) {
          final content = await file.readAsString();
          if (content.trim().isNotEmpty) {
            final map = jsonDecode(content) as Map<String, dynamic>;
            final restored = AppUserModel.fromMap(map);
            if (restored.email.isNotEmpty && restored.isActive) {
              // Validate role against dedicated APK module if applicable
              final flavor = AppModuleConfig.currentFlavor;
              if (_isRoleAllowedForFlavor(restored.role, flavor)) {
                _bootPersistedUser = restored;
                return restored;
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Session restore notice: $e');
    }
    return null;
  }

  static bool _isRoleAllowedForFlavor(String role, AppModuleType flavor) {
    if (flavor == AppModuleType.all) return true;
    if (flavor == AppModuleType.baiya) return role == 'baiya';
    if (flavor == AppModuleType.owner) return role == 'house_owner';
    if (flavor == AppModuleType.admin) return role == 'admin';
    return true;
  }

  static Future<void> persistUserSession(AppUserModel user) async {
    _bootPersistedUser = user;
    final encoded = jsonEncode(user.toMap());
    for (final file in _candidateSessionFiles()) {
      try {
        await file.writeAsString(encoded, flush: true);
      } catch (e) {
        debugPrint('Session save notice: $e');
      }
    }
  }

  static Future<void> clearPersistedSession() async {
    _bootPersistedUser = null;
    for (final file in _candidateSessionFiles()) {
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
  }

  Future<AppUserModel> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    final repo = _ref.read(firestoreRepositoryProvider);
    final matchedUser = await repo.authenticateAsync(email, password);
    if (matchedUser == null) {
      throw Exception('Invalid email or password.');
    }

    final activeFlavor = _ref.read(activeAppModuleProvider);
    if (!_isRoleAllowedForFlavor(matchedUser.role, activeFlavor)) {
      final expectedName = AppModuleConfig.appName(activeFlavor);
      throw Exception(
        'This is the $expectedName app. Please sign in with a valid $expectedName account.',
      );
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } catch (_) {}

    await persistUserSession(matchedUser);
    _ref.read(loggedInUserProvider.notifier).state = matchedUser;
    return matchedUser;
  }

  /// Syncs any profile changes (e.g., preferred voice language) to persistent session file
  Future<void> updatePersistedUser(AppUserModel updatedUser) async {
    await persistUserSession(updatedUser);
    _ref.read(loggedInUserProvider.notifier).state = updatedUser;
  }

  Future<void> signOut() async {
    await clearPersistedSession();
    _ref.read(loggedInUserProvider.notifier).state = null;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref),
);
