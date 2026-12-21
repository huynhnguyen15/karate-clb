import 'dart:async';

import 'package:clb_app/features/auth/account_deletion.dart';
import 'package:clb_app/features/auth/account_deletion_sheet.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/auth/coach_profile_bootstrap.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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

  test('lấy ID club-members rồi gỡ nhóm rồi mới xoá club-members', () async {
    final order = <String>[];
    final service = AccountDeletionService(
      AccountDeletionActions(
        reauthenticate: () async => order.add('reauth'),
        removeUidFromGroups: (uid) => leaveOwnGroupsForAccountDeletion(
          uid: uid,
          loadOwnMembershipIds: (_) async {
            order.add('ids');
            return ['cm-1'];
          },
          removeOwnIdsFromAllGroups: ({
            required uid,
            required memberDocIds,
          }) async {
            order.add('groups');
            expect(memberDocIds, ['cm-1']);
          },
        ),
        deleteOwnClubMembers: (_) async => order.add('members'),
        deleteUserProfile: (_) async => order.add('profile'),
        deleteAuthUser: () async => order.add('auth'),
      ),
    );

    await service.run('uid-1');

    expect(order, ['reauth', 'ids', 'groups', 'members', 'profile', 'auth']);
  });

  test('AccountDeletionException giữ lỗi gốc', () async {
    final cause = FirebaseAuthException(code: 'network-request-failed');
    final service = AccountDeletionService(
      AccountDeletionActions(
        reauthenticate: () async => throw cause,
        removeUidFromGroups: (_) async {},
        deleteOwnClubMembers: (_) async {},
        deleteUserProfile: (_) async {},
        deleteAuthUser: () async {},
      ),
    );

    try {
      await service.run('uid-1');
      fail('expected AccountDeletionException');
    } on AccountDeletionException catch (e) {
      expect(e.step, AccountDeletionStep.reauth);
      expect(e.cause, same(cause));
    }
  });

  test('lỗi mạng khi xoá hiện thông báo mạng, không bảo kiểm tra mật khẩu', () {
    expect(
      friendlyAccountDeletionError(
        AccountDeletionException(
          AccountDeletionStep.reauth,
          'network',
          FirebaseAuthException(code: 'network-request-failed'),
        ),
      ),
      'Mất kết nối mạng. Vui lòng thử lại.',
    );
    expect(
      friendlyAccountDeletionError(
        AccountDeletionException(
          AccountDeletionStep.groups,
          'offline',
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        ),
      ),
      'Mất kết nối mạng. Vui lòng thử lại.',
    );
    expect(
      friendlyAccountDeletionError(
        const AccountDeletionException(
          AccountDeletionStep.reauth,
          'SocketException: Failed host lookup',
        ),
      ),
      'Mất kết nối mạng. Vui lòng thử lại.',
    );
    expect(
      friendlyAccountDeletionError(
        AccountDeletionException(
          AccountDeletionStep.reauth,
          'wrong-password',
          FirebaseAuthException(code: 'wrong-password'),
        ),
      ),
      'Mật khẩu không đúng.',
    );
  });

  test('mỗi bước timeout 15 giây, trừ xác thực Google', () async {
    expect(kAccountDeletionStepTimeout, const Duration(seconds: 15));

    final timed = AccountDeletionService(
      AccountDeletionActions(
        reauthenticate: () => Completer<void>().future,
        removeUidFromGroups: (_) async {},
        deleteOwnClubMembers: (_) async {},
        deleteUserProfile: (_) async {},
        deleteAuthUser: () async {},
      ),
      stepTimeout: const Duration(milliseconds: 20),
    );
    await expectLater(
      timed.run('uid-1'),
      throwsA(
        isA<AccountDeletionException>().having(
          (e) => e.cause,
          'cause',
          isA<TimeoutException>(),
        ),
      ),
    );

    final googleReauth = AccountDeletionService(
      AccountDeletionActions(
        reauthenticate: () =>
            Future<void>.delayed(const Duration(milliseconds: 40)),
        removeUidFromGroups: (_) async {},
        deleteOwnClubMembers: (_) async {},
        deleteUserProfile: (_) async {},
        deleteAuthUser: () async {},
      ),
      stepTimeout: const Duration(milliseconds: 10),
      timeoutReauth: false,
    );
    await googleReauth.run('uid-1');
  });

  test('đăng xuất hoặc đổi tài khoản thì hạ cờ xoá', () async {
    final users = StreamController<User?>();
    addTearDown(users.close);
    final container = ProviderContainer(
      overrides: [
        authStateProvider.overrideWith((ref) => users.stream),
      ],
    );
    addTearDown(container.dispose);
    container.listen(accountDeletionAuthGuardProvider, (_, __) {});

    users.add(_FakeUser(uid: 'uid-1', email: 'a@example.com'));
    await container.read(authStateProvider.future);
    container.read(accountDeletionInProgressProvider.notifier).state = true;
    container.read(accountDeletionHoldProfileProvider.notifier).state = true;

    users.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(accountDeletionInProgressProvider), isFalse);
    expect(container.read(accountDeletionHoldProfileProvider), isFalse);

    users.add(_FakeUser(uid: 'uid-1', email: 'a@example.com'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    container.read(accountDeletionInProgressProvider.notifier).state = true;
    container.read(accountDeletionHoldProfileProvider.notifier).state = true;
    users.add(_FakeUser(uid: 'uid-2', email: 'b@example.com'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(container.read(accountDeletionInProgressProvider), isFalse);
    expect(container.read(accountDeletionHoldProfileProvider), isFalse);
  });

  test('huỷ giữa chừng thì không tự tạo lại users/{uid}', () async {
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
    container.read(accountDeletionHoldProfileProvider.notifier).state = true;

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
