import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clubs/club_provider.dart';
import '../clubs/coach_access.dart';
import 'auth_provider.dart';

/// Tạo hồ sơ tối thiểu khi HLV đã xác minh đăng nhập lần đầu.
final coachProfileBootstrapProvider = Provider<void>((ref) {
  ref.listen(authStateProvider, (_, __) => _maybeCreate(ref));
  ref.listen(userProfileProvider, (_, __) => _maybeCreate(ref));
  ref.listen(clubsStreamProvider, (_, __) => _maybeCreate(ref));
  Future.microtask(() => _maybeCreate(ref));
});

final _bootstrapInFlightProvider = StateProvider<bool>((ref) => false);

Future<void> _maybeCreate(Ref ref) async {
  if (ref.read(_bootstrapInFlightProvider)) return;
  final user = ref.read(authStateProvider).valueOrNull;
  if (user == null) return;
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
    await ref.read(authRepositoryProvider).saveUserProfile(user.uid, {
      ...payload,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });
  } catch (_) {
    // Router sẽ đưa về onboarding nếu hồ sơ vẫn chưa có.
  } finally {
    ref.read(_bootstrapInFlightProvider.notifier).state = false;
  }
}

/// True khi đang chờ tạo hồ sơ HLV, chưa nên đẩy sang /onboarding.
final coachBootstrapPendingProvider = Provider<bool>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return false;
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
