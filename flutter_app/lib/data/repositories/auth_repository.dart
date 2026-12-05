import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_module_config.dart';
import '../../firebase_options.dart';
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
  /// across app closes and phone restarts, while also verifying against
  /// Firestore that the account still exists and syncing its latest apartmentId/doorNumber.
  static Future<AppUserModel?> restorePersistedSessionOnLaunch() async {
    try {
      for (final file in _candidateSessionFiles()) {
        if (await file.exists()) {
          final content = await file.readAsString();
          if (content.trim().isNotEmpty) {
            final map = jsonDecode(content) as Map<String, dynamic>;
            final restored = AppUserModel.fromMap(map);
            if (restored.email.isNotEmpty && restored.isActive) {
              final flavor = AppModuleConfig.currentFlavor;
              if (!_isRoleAllowedForFlavor(restored.role, flavor)) {
                continue;
              }

              // If bootstrap admin, keep immediately
              if (restored.email.toLowerCase() ==
                  BaiyaFirestoreRepository.bootstrapAdminAccount.email
                      .toLowerCase()) {
                _bootPersistedUser = restored;
                return restored;
              }

              // Verify against live Firestore `users` collection so that if all data
              // was cleared or the user was recreated with a new apartmentId/doorNumber,
              // we either sync the latest user record or sign out the deleted account.
              try {
                final db = FirebaseFirestore.instanceFor(
                  app: Firebase.app(),
                  databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
                );
                final snap = await db
                    .collection('users')
                    .where('email', isEqualTo: restored.email.toLowerCase())
                    .get()
                    .timeout(const Duration(seconds: 5));
                if (snap.docs.isEmpty) {
                  // Account was removed during database reset — clear stale session
                  await clearPersistedSession();
                  return null;
                }
                final liveData =
                    Map<String, dynamic>.from(snap.docs.first.data());
                liveData['uid'] = snap.docs.first.id;
                final liveUser = AppUserModel.fromMap(liveData);
                await persistUserSession(liveUser);
                _bootPersistedUser = liveUser;
                return liveUser;
              } catch (_) {
                // If offline at boot, fall back to cached session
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

    await persistUserSession(matchedUser);
    _ref.read(loggedInUserProvider.notifier).state = matchedUser;
    return matchedUser;
  }

  /// Syncs any profile changes (e.g., preferred voice language or apartmentId) to persistent session file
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
