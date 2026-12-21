import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clubs/club_provider.dart';
import '../clubs/coach_access.dart';
import 'account_deletion.dart';
import 'auth_provider.dart';

const kCoachBootstrapTimeout = Duration(seconds: 15);

/// Ghi hồ sơ HLV. Test override để không đụng Firebase.
final coachProfileSaveProvider =
    Provider<Future<void> Function(String uid, Map<String, dynamic> data)>(
        (ref) {
  return (uid, data) =>
      ref.read(authRepositoryProvider).saveUserProfile(uid, data);
});

final coachBootstrapTimeoutProvider =
    Provider<Duration>((ref) => kCoachBootstrapTimeout);

/// Uid đã lưu hồ sơ HLV thất bại hoặc timeout. Đổi tài khoản thì xoá.
final coachBootstrapFailedUidProvider = StateProvider<String?>((ref) => null);

/// Tạo hồ sơ tối thiểu khi HLV đã xác minh đăng nhập lần đầu.
final coachProfileBootstrapProvider = Provider<void>((ref) {
  ref.listen(authStateProvider, (prev, next) {
    final nextUid = next.valueOrNull?.uid;
    final failedUid = ref.read(coachBootstrapFailedUidProvider);
    if (failedUid != null && failedUid != nextUid) {
      ref.read(coachBootstrapFailedUidProvider.notifier).state = null;
    }
    _maybeCreate(ref);
  });
  ref.listen(userProfileProvider, (_, __) => _maybeCreate(ref));
  ref.listen(clubsStreamProvider, (_, __) => _maybeCreate(ref));
  ref.listen(accountDeletionInProgressProvider, (_, __) => _maybeCreate(ref));
  ref.listen(accountDeletionHoldProfileProvider, (_, __) => _maybeCreate(ref));
  Future.microtask(() => _maybeCreate(ref));
});

final _bootstrapInFlightProvider = StateProvider<bool>((ref) => false);

Future<void> _maybeCreate(Ref ref) async {
  if (ref.read(_bootstrapInFlightProvider)) return;
  if (ref.read(accountDeletionInProgressProvider)) return;
  if (ref.read(accountDeletionHoldProfileProvider)) return;
  final user = ref.read(authStateProvider).valueOrNull;
  if (user == null) return;
  if (ref.read(coachBootstrapFailedUidProvider) == user.uid) return;
  final profileAsync = ref.read(userProfileProvider);
  if (!profileAsync.hasValue || profileAsync.valueOrNull != null) return;
  final clubsAsync = ref.read(clubsStreamProvider);
  if (!clubsAsync.hasValue) return;

  final payload = coachBootstrapProfile(
    emailVerified: user.emailVerified,
    email: user.email,
    clubs: clubsAsync.valueOrNull ?? const [],
  );
  if (payload == null) return;

  ref.read(_bootstrapInFlightProvider.notifier).state = true;
  try {
    await ref
        .read(coachProfileSaveProvider)(user.uid, {
          ...payload,
          'createdAt': Timestamp.fromDate(DateTime.now()),
        })
        .timeout(ref.read(coachBootstrapTimeoutProvider));
  } catch (_) {
    // Đánh dấu thất bại để pending = false, router đưa về /onboarding.
    ref.read(coachBootstrapFailedUidProvider.notifier).state = user.uid;
  } finally {
    ref.read(_bootstrapInFlightProvider.notifier).state = false;
  }
}

/// True khi đang chờ tạo hồ sơ HLV, chưa nên đẩy sang /onboarding.
final coachBootstrapPendingProvider = Provider<bool>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return false;
  if (ref.watch(accountDeletionInProgressProvider)) return false;
  if (ref.watch(accountDeletionHoldProfileProvider)) return false;
  if (ref.watch(coachBootstrapFailedUidProvider) == user.uid) return false;
  final profileAsync = ref.watch(userProfileProvider);
  if (!profileAsync.hasValue || profileAsync.valueOrNull != null) {
    return false;
  }
  if (ref.watch(_bootstrapInFlightProvider)) return true;
  final clubsAsync = ref.watch(clubsStreamProvider);
  if (!clubsAsync.hasValue && !clubsAsync.hasError) return true;
  if (clubsAsync.hasError) return false;
  return coachBootstrapProfile(
        emailVerified: user.emailVerified,
        email: user.email,
        clubs: clubsAsync.valueOrNull ?? const [],
      ) !=
      null;
});
