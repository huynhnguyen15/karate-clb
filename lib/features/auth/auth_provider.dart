import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clubs/club_provider.dart';
import 'auth_repository.dart';
import '../clubs/coach_access.dart';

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

/// True khi role đã xác định, không nháy menu/redirect lúc đang tải.
final roleReadyProvider = Provider<bool>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return true;
  final profileAsync = ref.watch(userProfileProvider);
  if (!profileAsync.hasValue) return false;
  final profile = profileAsync.valueOrNull;
  if (profile == null) return true;
  if (profile['role'] == 'admin') return true;
  return ref.watch(coachClubsReadyProvider);
});

// 'admin' | 'coach' | 'member_user' | null (guest, chưa hồ sơ, hoặc đang tải)
final userRoleProvider = Provider<String?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  final profileAsync = ref.watch(userProfileProvider);
  return resolveUserRole(
    isGuest: user == null,
    profileLoaded: profileAsync.hasValue,
    profile: profileAsync.valueOrNull,
    coachClubsLoaded: ref.watch(coachClubsReadyProvider),
    coachClubCount: ref.watch(coachClubsProvider).length,
  );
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

final hasGoogleLoginProvider = Provider<bool>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull ??
      ref.read(authRepositoryProvider).currentUser;
  if (user == null) return false;
  return user.providerData.any((p) => p.providerId == 'google.com');
});

bool _isFormerCoach(Ref ref) {
  return isFormerCoachProfile(
    profile: ref.watch(userProfileProvider).valueOrNull,
    coachClubsReady: ref.watch(coachClubsReadyProvider),
    coachClubCount: ref.watch(coachClubsProvider).length,
  );
}

final currentUserClubIdProvider = Provider<String?>((ref) {
  if (ref.watch(isCoachProvider)) {
    return ref.watch(selectedClubIdProvider);
  }
  if (_isFormerCoach(ref)) {
    final membership = ref.watch(effectiveClubMembershipProvider);
    if (membership.isActive) return membership.member?.clubId;
    return null;
  }
  return ref.watch(userProfileProvider).valueOrNull?['clubId'] as String?;
});

final currentUserRegionIdProvider = Provider<String?>((ref) {
  if (ref.watch(isCoachProvider)) {
    return ref.watch(selectedCoachClubProvider)?.regionId;
  }
  if (_isFormerCoach(ref)) {
    final membership = ref.watch(effectiveClubMembershipProvider);
    if (membership.isActive) return membership.member?.regionId;
    return null;
  }
  return ref.watch(userProfileProvider).valueOrNull?['regionId'] as String?;
});

final currentUserClubNameProvider = Provider<String?>((ref) {
  if (ref.watch(isCoachProvider)) {
    return ref.watch(selectedCoachClubProvider)?.name;
  }
  if (_isFormerCoach(ref)) {
    final membership = ref.watch(effectiveClubMembershipProvider);
    if (membership.isActive) {
      return membership.member?.clubName ?? membership.clubName;
    }
    return null;
  }
  return ref.watch(userProfileProvider).valueOrNull?['clubName'] as String?;
});
