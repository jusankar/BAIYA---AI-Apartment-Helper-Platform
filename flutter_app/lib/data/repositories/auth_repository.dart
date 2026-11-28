import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/work_order_model.dart';

final currentAppUserProvider = StreamProvider<AppUserModel?>((ref) {
  return FirebaseAuth.instance.authStateChanges().asyncMap((User? firebaseUser) async {
    if (firebaseUser == null) return null;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUserModel.fromMap(doc.data()!);
  });
});

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserCredential> signInWithEmailPassword(String email, String password) {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signOut() => _auth.signOut();
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());
