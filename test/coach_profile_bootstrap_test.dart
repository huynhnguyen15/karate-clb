import 'dart:async';

import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/auth/coach_profile_bootstrap.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUser extends Fake implements User {
  _FakeUser({
    required this.uid,
    required this.email,
    this.emailVerified = true,
  });

  @override
  final String uid;
  @override
  final String? email;
  @override
  final bool emailVerified;
}

final _testUserProvider = StateProvider<User?>((ref) {
  return _FakeUser(uid: 'uid-1', email: 'hlv@mail.com');
});

final _testProfileProvider =
    StateProvider<Map<String, dynamic>?>((ref) => null);

ClubModel _akabane() {
  return ClubModel(
    id: 'akabane',
    name: 'Akabane',
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: const [ClubCoach(email: 'hlv@mail.com', name: 'Hải')],
    coachEmails: const ['hlv@mail.com'],
    createdAt: DateTime(2024, 1, 1),
  );
}

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(const Duration(milliseconds: 20));
}

Future<void> _waitUntil(bool Function() done) async {
  for (var i = 0; i < 50; i++) {
    if (done()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  test('lưu hồ sơ HLV lỗi thì pending = false để vào /onboarding', () async {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream<User?>.value(ref.watch(_testUserProvider)),
        ),
        userProfileProvider.overrideWith(
          (ref) => Stream<Map<String, dynamic>?>.value(
            ref.watch(_testProfileProvider),
          ),
        ),
        clubsStreamProvider.overrideWith(
          (ref) => Stream.value([_akabane()]),
        ),
        coachProfileSaveProvider.overrideWith((ref) {
          return (uid, data) async {
            throw Exception('save failed');
          };
        }),
      ],
    );
    addTearDown(container.dispose);

    container.listen(coachProfileBootstrapProvider, (_, __) {});
    container.listen(coachBootstrapPendingProvider, (_, __) {});
    await container.read(authStateProvider.future);
    await container.read(userProfileProvider.future);
    await container.read(clubsStreamProvider.future);
    await _waitUntil(
      () => container.read(coachBootstrapFailedUidProvider) == 'uid-1',
    );

    expect(container.read(coachBootstrapPendingProvider), isFalse);
    expect(container.read(coachBootstrapFailedUidProvider), 'uid-1');
  });

  test('lưu hồ sơ HLV timeout thì pending = false', () async {
    final hang = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream<User?>.value(ref.watch(_testUserProvider)),
        ),
        userProfileProvider.overrideWith(
          (ref) => Stream<Map<String, dynamic>?>.value(
            ref.watch(_testProfileProvider),
          ),
        ),
        clubsStreamProvider.overrideWith(
          (ref) => Stream.value([_akabane()]),
        ),
        coachBootstrapTimeoutProvider.overrideWith(
          (ref) => const Duration(milliseconds: 40),
        ),
        coachProfileSaveProvider.overrideWith((ref) {
          return (uid, data) => hang.future;
        }),
      ],
    );
    addTearDown(container.dispose);

    container.listen(coachProfileBootstrapProvider, (_, __) {});
    await container.read(authStateProvider.future);
    await container.read(userProfileProvider.future);
    await container.read(clubsStreamProvider.future);
    await _waitUntil(
      () => container.read(coachBootstrapFailedUidProvider) == 'uid-1',
    );

    expect(container.read(coachBootstrapPendingProvider), isFalse);
    expect(container.read(coachBootstrapFailedUidProvider), 'uid-1');
  });

  test('đổi tài khoản thì xoá dấu thất bại bootstrap', () async {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream<User?>.value(ref.watch(_testUserProvider)),
        ),
        userProfileProvider.overrideWith(
          (ref) => Stream<Map<String, dynamic>?>.value(
            ref.watch(_testProfileProvider),
          ),
        ),
        clubsStreamProvider.overrideWith(
          (ref) => Stream.value([_akabane()]),
        ),
        coachProfileSaveProvider.overrideWith((ref) {
          return (uid, data) async {
            if (uid == 'uid-1') throw Exception('save failed');
          };
        }),
      ],
    );
    addTearDown(container.dispose);

    container.listen(coachProfileBootstrapProvider, (_, __) {});
    await container.read(authStateProvider.future);
    await container.read(userProfileProvider.future);
    await container.read(clubsStreamProvider.future);
    await _waitUntil(
      () => container.read(coachBootstrapFailedUidProvider) == 'uid-1',
    );
    expect(container.read(coachBootstrapFailedUidProvider), 'uid-1');

    container.read(_testUserProvider.notifier).state =
        _FakeUser(uid: 'uid-2', email: 'hlv@mail.com');
    await _flush();
    await container.read(authStateProvider.future);
    await _waitUntil(
      () => container.read(authStateProvider).valueOrNull?.uid == 'uid-2',
    );

    expect(container.read(coachBootstrapFailedUidProvider), isNull);
  });

  test('hồ sơ xuất hiện sau khi bootstrap lỗi thì pending vẫn false', () async {
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream<User?>.value(ref.watch(_testUserProvider)),
        ),
        userProfileProvider.overrideWith(
          (ref) => Stream<Map<String, dynamic>?>.value(
            ref.watch(_testProfileProvider),
          ),
        ),
        clubsStreamProvider.overrideWith(
          (ref) => Stream.value([_akabane()]),
        ),
        coachProfileSaveProvider.overrideWith((ref) {
          return (uid, data) async {
            throw Exception('save failed');
          };
        }),
      ],
    );
    addTearDown(container.dispose);

    container.listen(coachProfileBootstrapProvider, (_, __) {});
    await container.read(authStateProvider.future);
    await container.read(userProfileProvider.future);
    await container.read(clubsStreamProvider.future);
    await _waitUntil(
      () => container.read(coachBootstrapFailedUidProvider) == 'uid-1',
    );
    expect(container.read(coachBootstrapPendingProvider), isFalse);

    container.read(_testProfileProvider.notifier).state = {
      'fullName': 'Hải',
      'email': 'hlv@mail.com',
      'role': 'member_user',
    };
    await _flush();
    await container.read(userProfileProvider.future);

    expect(container.read(hasProfileProvider), isTrue);
    expect(container.read(coachBootstrapPendingProvider), isFalse);
  });
}
