import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

// Streams the full Firestore profile for the logged-in user.
// Null when the account has no `users/{uid}` document yet (needs onboarding).
final userProfileProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).userProfileStream();
});

/// True when the profile stream has loaded and `users/{uid}` exists.
final hasProfileProvider = Provider<bool>((ref) {
  final profileAsync = ref.watch(userProfileProvider);
  if (!profileAsync.hasValue) return false;
  return profileAsync.valueOrNull != null;
});

// 'admin' | 'coach' | 'member_user' | null (guest or no profile yet)
final userRoleProvider = Provider<String?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return null;
  return ref.watch(userProfileProvider).valueOrNull?['role'] as String?;
});

final isAdminProvider = Provider<bool>((ref) {
  return ref.watch(userRoleProvider) == 'admin';
});

final isCoachProvider = Provider<bool>((ref) {
  return ref.watch(userRoleProvider) == 'coach';
});

final isMemberProvider = Provider<bool>((ref) {
  return ref.watch(userRoleProvider) == 'member_user';
});

final isGuestProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).valueOrNull == null;
});

// True when authenticated (admin, coach, or member)
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).valueOrNull != null;
});

final currentUidProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.uid ??
      ref.read(authRepositoryProvider).currentUser?.uid;
});

final hasPasswordLoginProvider = Provider<bool>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull ??
      ref.read(authRepositoryProvider).currentUser;
  if (user == null) return false;
  return user.providerData.any((p) => p.providerId == 'password');
});

final currentUserClubIdProvider = Provider<String?>((ref) {
  return ref.watch(userProfileProvider).valueOrNull?['clubId'] as String?;
});

final currentUserRegionIdProvider = Provider<String?>((ref) {
  return ref.watch(userProfileProvider).valueOrNull?['regionId'] as String?;
});
