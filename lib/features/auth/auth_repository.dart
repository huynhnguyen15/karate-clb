import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/app_config.dart';

String normalizeInviteEmail(String email) => email.trim().toLowerCase();

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _users = FirebaseFirestore.instance.collection('users');
  bool _googleInitialized = false;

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

  bool isSignInWithEmailLink(String emailLink) {
    if (emailLink.trim().isEmpty) return false;
    return _auth.isSignInWithEmailLink(emailLink);
  }

  Future<void> sendSignInLinkToEmail({
    required String email,
    required String url,
  }) async {
    await _auth.sendSignInLinkToEmail(
      email: normalizeInviteEmail(email),
      actionCodeSettings: ActionCodeSettings(
        url: url,
        handleCodeInApp: true,
      ),
    );
  }

  Future<void> signInWithEmailLink({
    required String email,
    required String emailLink,
  }) async {
    await _auth.signInWithEmailLink(
      email: normalizeInviteEmail(email),
      emailLink: emailLink,
    );
  }

  /// Signs in with Google. Returns `false` when the user cancels the flow.
  Future<bool> signInWithGoogle() async {
    if (kIsWeb) {
      try {
        await _auth.signInWithPopup(GoogleAuthProvider());
        return true;
      } on FirebaseAuthException catch (e) {
        if (_isGoogleCancel(e.code)) return false;
        rethrow;
      }
    }

    await _ensureGoogleInitialized();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'missing-id-token',
          message: 'Google Sign-In did not return an ID token.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await _auth.signInWithCredential(credential);
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    }
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    final iosClientId = AppConfig.googleIosClientId;
    final serverClientId = AppConfig.googleServerClientId;
    await GoogleSignIn.instance.initialize(
      clientId: (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
          ? (iosClientId.isEmpty ? null : iosClientId)
          : null,
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );
    _googleInitialized = true;
  }

  bool _isGoogleCancel(String code) {
    return code == 'popup-closed-by-user' ||
        code == 'cancelled-popup-request' ||
        code == 'web-context-cancelled';
  }

  Future<String?> getUserRole() async {
    if (currentUser == null) return null;
    final doc = await _users.doc(currentUser!.uid).get();
    if (!doc.exists) return null;
    return (doc.data() as Map<String, dynamic>)['role'] as String?;
  }

  // Reactive stream of the current user's Firestore profile.
  // Emits null when the document does not exist.
  Stream<Map<String, dynamic>?> userProfileStream() {
    final uid = currentUser?.uid;
    if (uid == null) return Stream.value(null);
    return _users.doc(uid).snapshots().map((s) {
      if (!s.exists) return null;
      return s.data() as Map<String, dynamic>;
    });
  }

  Future<void> saveUserProfile(String uid, Map<String, dynamic> data) async {
    await _users.doc(uid).set(data, SetOptions(merge: true));
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.',
      );
    }
    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  bool get hasPasswordProvider {
    final user = _auth.currentUser;
    if (user == null) return false;
    return user.providerData.any((p) => p.providerId == 'password');
  }

  bool get hasGoogleProvider {
    final user = _auth.currentUser;
    if (user == null) return false;
    return user.providerData.any((p) => p.providerId == 'google.com');
  }

  Future<void> reauthenticateWithPassword(String password) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.',
      );
    }
    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    await user.reauthenticateWithCredential(credential);
  }

  /// Returns `false` when the user cancels Google reauth.
  Future<bool> reauthenticateWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.',
      );
    }
    if (kIsWeb) {
      try {
        await user.reauthenticateWithPopup(GoogleAuthProvider());
        return true;
      } on FirebaseAuthException catch (e) {
        if (_isGoogleCancel(e.code)) return false;
        rethrow;
      }
    }

    await _ensureGoogleInitialized();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'missing-id-token',
          message: 'Google Sign-In did not return an ID token.',
        );
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await user.reauthenticateWithCredential(credential);
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    }
  }

  Future<void> deleteUserProfile(String uid) async {
    if (uid.isEmpty) return;
    await _users.doc(uid).delete();
  }

  Future<void> deleteAuthUser() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.delete();
  }

  /// Đăng xuất phiên Google trên máy. Lỗi bỏ qua khi gọi sau khi xoá tài khoản.
  Future<void> signOutGoogle() async {
    if (kIsWeb || !AppConfig.enableGoogleSignIn) return;
    try {
      await _ensureGoogleInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Google Sign-In may be unused (email/password session).
    }
  }

  Future<void> signOut() async {
    await signOutGoogle();
    await _auth.signOut();
  }
}
