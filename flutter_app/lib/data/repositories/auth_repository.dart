import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/work_order_model.dart';
import 'firestore_repository.dart';

final loggedInUserProvider = StateProvider<AppUserModel?>((ref) => null);

class AuthRepository {
  final Ref _ref;
  AuthRepository(this._ref);

  Future<AppUserModel> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    final repo = _ref.read(firestoreRepositoryProvider);
    final matchedUser = await repo.authenticateAsync(email, password);
    if (matchedUser == null) {
      throw Exception('Invalid email or password.');
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } catch (_) {}

    _ref.read(loggedInUserProvider.notifier).state = matchedUser;
    return matchedUser;
  }

  Future<void> signOut() async {
    _ref.read(loggedInUserProvider.notifier).state = null;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref),
);
