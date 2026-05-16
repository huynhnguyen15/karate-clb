import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _users = FirebaseFirestore.instance.collection('users');

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<String> signUp(String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    return cred.user!.uid;
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Returns 'admin' for existing accounts with no Firestore document (backward compat)
  Future<String?> getUserRole() async {
    if (currentUser == null) return null;
    final doc = await _users.doc(currentUser!.uid).get();
    if (!doc.exists) return 'admin';
    return (doc.data() as Map<String, dynamic>)['role'] as String?;
  }

  // Reactive stream of the current user's Firestore profile
  Stream<Map<String, dynamic>?> userProfileStream() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _users.doc(uid).snapshots().map((s) {
      if (!s.exists) return {'role': 'admin'};
      return s.data() as Map<String, dynamic>;
    });
  }

  Future<void> saveUserProfile(String uid, Map<String, dynamic> data) async {
    await _users.doc(uid).set(data, SetOptions(merge: true));
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
