import 'dart:async';
import 'dart:io';

import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/signup_screen.dart';
import 'package:clb_app/features/clubs/club_join_request.dart';
import 'package:clb_app/features/clubs/club_member_model.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:clb_app/features/clubs/optional_club_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

ClubModel _otherKantoClub() {
  return ClubModel(
    id: 'other',
    name: 'Nerima',
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: const [ClubCoach(email: 'hlv@mail.com', name: 'Hải')],
    coachEmails: const ['hlv@mail.com'],
    createdAt: DateTime(2024, 1, 1),
  );
}

class _FakeJoinStore implements ClubMemberJoinStore {
  final members = <ClubMemberModel>[];
  ClubMemberModel? byUserId;
  ClubMemberModel? byEmail;
  Object? addError;

  @override
  Future<void> addMember(ClubMemberModel member) async {
    if (addError != null) throw addError!;
    members.add(member);
  }

  @override
  Future<ClubMemberModel?> findByEmail(String email) async => byEmail;

  @override
  Future<ClubMemberModel?> findByUserId(String userId) async => byUserId;
}

class _PickerHost extends StatefulWidget {
  const _PickerHost();

  @override
  State<_PickerHost> createState() => _PickerHostState();
}

class _PickerHostState extends State<_PickerHost> {
  final formKey = GlobalKey<FormState>();
  bool joinNow = true;
  String? selectedRegionId;
  ClubModel? selectedClub;
  bool submitted = false;
  String? clubError;

  void submit() {
    final valid = formKey.currentState!.validate();
    final error = validateOptionalClubJoin(joinNow: joinNow, club: selectedClub);
    setState(() => clubError = error);
    if (!valid || error != null) return;
    setState(() => submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: appTheme,
      home: Scaffold(
        body: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              OptionalClubPicker(
                joinNow: joinNow,
                selectedRegionId: selectedRegionId,
                selectedClub: selectedClub,
                onJoinNowChanged: (v) => setState(() => joinNow = v),
                onRegionChanged: (v) => setState(() => selectedRegionId = v),
                onClubChanged: (v) => setState(() => selectedClub = v),
              ),
              if (clubError != null) Text(clubError!),
              FilledButton(
                onPressed: submit,
                child: const Text('Tạo tài khoản'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _pumpPicker(
  WidgetTester tester, {
  required List<ClubModel> clubs,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clubsStreamProvider.overrideWith((ref) => Stream.value(clubs)),
      ],
      child: const _PickerHost(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('tắt switch thì không tạo club-members', () async {
    final store = _FakeJoinStore();
    final result = await joinClubAfterAccountCreated(
      joinNow: false,
      club: _akabane(),
      store: store,
      userId: 'uid-1',
      memberName: 'Nguyễn Văn A',
      memberEmail: 'a@example.com',
    );

    expect(result.status, AfterSignupClubJoinStatus.skipped);
    expect(store.members, isEmpty);
  });

  test('bật switch thì gửi pending với uid, tên, email hồ sơ vừa tạo', () async {
    final store = _FakeJoinStore();
    final club = _akabane();
    final result = await joinClubAfterAccountCreated(
      joinNow: true,
      club: club,
      store: store,
      userId: 'uid-1',
      memberName: 'Nguyễn Văn A',
      memberEmail: 'a@example.com',
    );

    expect(result.status, AfterSignupClubJoinStatus.joined);
    expect(result.clubName, 'Akabane');
    expect(store.members, hasLength(1));
    final member = store.members.single;
    expect(member.userId, 'uid-1');
    expect(member.memberName, 'Nguyễn Văn A');
    expect(member.memberEmail, 'a@example.com');
    expect(member.clubId, 'akabane');
    expect(member.status, 'pending');
  });

  test('lỗi bước CLB thì trả failed, không ném ra ngoài', () async {
    final store = _FakeJoinStore()..addError = Exception('denied');
    final result = await joinClubAfterAccountCreated(
      joinNow: true,
      club: _akabane(),
      store: store,
      userId: 'uid-1',
      memberName: 'Nguyễn Văn A',
      memberEmail: 'a@example.com',
    );

    expect(result.status, AfterSignupClubJoinStatus.failed);
    expect(store.members, isEmpty);
  });

  test('requestPendingClubJoin tạo pending — dùng chung với club_join', () async {
    final store = _FakeJoinStore();
    await requestPendingClubJoin(
      store: store,
      userId: 'uid-1',
      memberName: 'Nguyễn Văn A',
      memberEmail: 'a@example.com',
      club: _akabane(),
      joinedAt: DateTime(2026, 12, 21),
    );

    expect(store.members.single.status, 'pending');
    expect(store.members.single.clubName, 'Akabane');
  });

  test('đã pending thì requestPendingClubJoin không tạo thêm', () async {
    final store = _FakeJoinStore()
      ..byUserId = ClubMemberModel(
        id: 'm1',
        clubId: 'akabane',
        clubName: 'Akabane',
        regionId: 'kanto',
        regionName: 'Kanto',
        userId: 'uid-1',
        memberName: 'Nguyễn Văn A',
        memberEmail: 'a@example.com',
        status: 'pending',
        joinedAt: DateTime(2026, 1, 1),
      );

    await expectLater(
      requestPendingClubJoin(
        store: store,
        userId: 'uid-1',
        memberName: 'Nguyễn Văn A',
        memberEmail: 'a@example.com',
        club: _akabane(),
      ),
      throwsA(isA<ClubJoinException>()),
    );
    expect(store.members, isEmpty);
  });

  test('club_join, signup và onboarding gọi hàm tạo pending dùng chung', () {
    final join = File('lib/features/clubs/club_join_screen.dart').readAsStringSync();
    final signup = File('lib/features/auth/signup_screen.dart').readAsStringSync();
    final onboarding =
        File('lib/features/auth/onboarding_screen.dart').readAsStringSync();
    final repo =
        File('lib/features/clubs/club_member_repository.dart').readAsStringSync();

    expect(join, contains('requestPendingJoin'));
    expect(signup, contains('joinClubAfterAccountCreated'));
    expect(onboarding, contains('joinClubAfterAccountCreated'));
    expect(signup, contains('bool _joinClubNow = true'));
    expect(onboarding, contains('bool _joinClubNow = true'));
    expect(repo, contains('requestPendingClubJoin'));
    expect(signup, isNot(contains('ClubMemberModel(')));
    expect(onboarding, isNot(contains('ClubMemberModel(')));
    expect(join, isNot(contains('addMember(')));
  });

  testWidgets('switch mặc định bật, chọn sẵn Kanto + Akabane', (tester) async {
    await _pumpPicker(tester, clubs: [_akabane()]);

    expect(find.text('Câu lạc bộ (không bắt buộc)'), findsOneWidget);
    expect(find.text('Đăng ký vào câu lạc bộ ngay'), findsOneWidget);
    final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(tile.value, isTrue);
    expect(find.text('Khu vực *'), findsOneWidget);
    expect(find.text('Câu lạc bộ *'), findsOneWidget);
    final host = tester.state<_PickerHostState>(find.byType(_PickerHost));
    expect(host.selectedRegionId, 'kanto');
    expect(host.selectedClub?.name, 'Akabane');
  });

  testWidgets('tắt switch thì submit được, không cần chọn CLB', (tester) async {
    await _pumpPicker(tester, clubs: [_akabane()]);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pumpAndSettle();

    final host = tester.state<_PickerHostState>(find.byType(_PickerHost));
    expect(host.joinNow, isFalse);
    expect(host.submitted, isTrue);
  });

  testWidgets('bật switch mà chưa chọn CLB thì không submit', (tester) async {
    await _pumpPicker(tester, clubs: const []);

    expect(find.text('Khu vực *'), findsOneWidget);
    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pumpAndSettle();

    final host = tester.state<_PickerHostState>(find.byType(_PickerHost));
    expect(host.joinNow, isTrue);
    expect(host.submitted, isFalse);
    expect(find.text('Vui lòng chọn câu lạc bộ'), findsWidgets);
  });

  testWidgets('danh sách CLB chưa tải xong thì bật switch nhưng để trống CLB',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final clubs = StreamController<List<ClubModel>>();
    addTearDown(clubs.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clubsStreamProvider.overrideWith((ref) => clubs.stream),
        ],
        child: const _PickerHost(),
      ),
    );
    await tester.pump();

    final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(tile.value, isTrue);
    final host = tester.state<_PickerHostState>(find.byType(_PickerHost));
    expect(host.selectedClub, isNull);

    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pump();

    expect(host.submitted, isFalse);
    expect(find.text('Vui lòng chọn câu lạc bộ'), findsWidgets);
  });

  testWidgets('không có Akabane thì bật switch nhưng để trống CLB',
      (tester) async {
    await _pumpPicker(tester, clubs: [_otherKantoClub()]);

    final host = tester.state<_PickerHostState>(find.byType(_PickerHost));
    expect(host.joinNow, isTrue);
    expect(host.selectedClub, isNull);
    expect(find.text('Khu vực *'), findsOneWidget);

    await tester.tap(find.text('Tạo tài khoản'));
    await tester.pumpAndSettle();

    expect(host.submitted, isFalse);
    expect(find.text('Vui lòng chọn câu lạc bộ'), findsWidgets);
  });

  testWidgets('SignupScreen có khối CLB không bắt buộc, switch bật',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clubsStreamProvider.overrideWith((ref) => Stream.value([_akabane()])),
        ],
        child: MaterialApp(
          theme: appTheme,
          home: const SignupScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Câu lạc bộ (không bắt buộc)'), findsOneWidget);
    final tile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(tile.value, isTrue);
    expect(find.text('Khu vực *'), findsOneWidget);
  });
}
