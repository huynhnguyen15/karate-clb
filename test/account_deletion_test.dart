import 'package:clb_app/features/auth/account_deletion.dart';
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
  });

  @override
  final String uid;
  @override
  final String? email;
  @override
  bool get emailVerified => true;
}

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

void main() {
  test('xoá tài khoản chạy đúng thứ tự các bước', () async {
    final order = <String>[];
    final service = AccountDeletionService(
      AccountDeletionActions(
        reauthenticate: () async => order.add('reauth'),
        removeUidFromGroups: (_) async => order.add('groups'),
        deleteOwnClubMembers: (_) async => order.add('members'),
        deleteUserProfile: (_) async => order.add('profile'),
        deleteAuthUser: () async => order.add('auth'),
      ),
    );

    await service.run('uid-1');

    expect(order, ['reauth', 'groups', 'members', 'profile', 'auth']);
  });

  test('lỗi giữa chừng thì bấm lại chạy tiếp từ đầu, bước đã xong không hỏng',
      () async {
    final order = <String>[];
    var failMembers = true;
    final service = AccountDeletionService(
      AccountDeletionActions(
        reauthenticate: () async => order.add('reauth'),
        removeUidFromGroups: (_) async => order.add('groups'),
        deleteOwnClubMembers: (_) async {
          order.add('members');
          if (failMembers) {
            failMembers = false;
            throw Exception('members failed');
          }
        },
        deleteUserProfile: (_) async => order.add('profile'),
        deleteAuthUser: () async => order.add('auth'),
      ),
    );

    await expectLater(
      service.run('uid-1'),
      throwsA(isA<AccountDeletionException>()),
    );
    expect(order, ['reauth', 'groups', 'members']);

    await service.run('uid-1');
    expect(order, [
      'reauth',
      'groups',
      'members',
      'reauth',
      'groups',
      'members',
      'profile',
      'auth',
    ]);
  });

  test('đang xoá tài khoản thì không đẩy về /onboarding', () {
    expect(
      redirectDuringAccountDeletion(
        deletionInProgress: true,
        signedIn: true,
        location: '/profile',
      ),
      isNull,
    );
    expect(
      redirectDuringAccountDeletion(
        deletionInProgress: true,
        signedIn: false,
        location: '/profile',
      ),
      '/logged-out',
    );
    expect(
      redirectDuringAccountDeletion(
        deletionInProgress: false,
        signedIn: true,
        location: '/profile',
      ),
      isNull,
    );
  });

  test('đang xoá tài khoản thì bootstrap HLV không tạo lại users/{uid}',
      () async {
    var saved = 0;
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith(
          (ref) => Stream<User?>.value(
            _FakeUser(uid: 'uid-1', email: 'hlv@mail.com'),
          ),
        ),
        userProfileProvider.overrideWith(
          (ref) => Stream<Map<String, dynamic>?>.value(null),
        ),
        clubsStreamProvider.overrideWith(
          (ref) => Stream.value([_akabane()]),
        ),
        coachProfileSaveProvider.overrideWith((ref) {
          return (uid, data) async {
            saved += 1;
          };
        }),
      ],
    );
    addTearDown(container.dispose);
    container.read(accountDeletionInProgressProvider.notifier).state = true;

    container.listen(coachProfileBootstrapProvider, (_, __) {});
    container.listen(coachBootstrapPendingProvider, (_, __) {});
    await container.read(authStateProvider.future);
    await container.read(userProfileProvider.future);
    await container.read(clubsStreamProvider.future);
    await Future<void>.delayed(const Duration(milliseconds: 40));

    expect(saved, 0);
    expect(container.read(coachBootstrapPendingProvider), isFalse);
  });
}
