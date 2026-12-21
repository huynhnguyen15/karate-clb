import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/clubs/admin_club_detail_screen.dart';
import 'package:clb_app/features/clubs/club_member_model.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:clb_app/features/clubs/club_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

ClubMemberModel _member({
  required String id,
  required String name,
  required String email,
  String status = 'active',
  String clubId = 'akabane',
}) {
  return ClubMemberModel(
    id: id,
    clubId: clubId,
    clubName: 'Akabane',
    regionId: 'kanto',
    regionName: 'Kanto',
    userId: 'u-$id',
    memberName: name,
    memberEmail: email,
    status: status,
    joinedAt: DateTime(2024, 1, 1),
  );
}

ClubModel _akabaneClub({
  List<ClubCoach> coaches = const [
    ClubCoach(email: 'hlv@mail.com', name: 'HLV Hiện Tại'),
  ],
}) {
  return ClubModel(
    id: 'akabane',
    name: 'Akabane',
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: coaches,
    coachEmails: coaches.map((c) => c.email).toList(),
    createdAt: DateTime(2024, 1, 1),
  );
}

class _FakeClubRepository extends ClubRepository {
  String? addedClubId;
  String? addedName;
  String? addedEmail;
  int addCoachCalls = 0;

  @override
  Future<void> addCoach({
    required String clubId,
    required String name,
    required String email,
  }) async {
    addCoachCalls++;
    addedClubId = clubId;
    addedName = name;
    addedEmail = email;
  }
}

Future<void> _pumpDetail(
  WidgetTester tester, {
  required ClubModel club,
  required List<ClubMemberModel> members,
  ClubRepository? repository,
}) async {
  final router = GoRouter(
    initialLocation: '/admin/clubs/${club.id}',
    routes: [
      GoRoute(
        path: '/admin/clubs',
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: '/admin/clubs/:id',
        builder: (context, state) => AdminClubDetailScreen(
          clubId: state.pathParameters['id']!,
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clubByIdProvider.overrideWith((ref, id) => Stream.value(club)),
        allClubMembersStreamProvider.overrideWith(
          (ref) => Stream.value(members),
        ),
        clubMembersStreamProvider.overrideWith(
          (ref, clubId) => Stream.value(
            members.where((m) => m.clubId == clubId).toList(),
          ),
        ),
        clubCoachInvitesProvider.overrideWith(
          (ref, clubId) => Stream.value(const []),
        ),
        if (repository != null)
          clubRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(
        theme: appTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('lọc thành viên active, ẩn HLV hiện có, tìm theo tên/email', () {
    final members = [
      _member(id: '1', name: 'Nguyễn Văn An', email: 'an@mail.com'),
      _member(
        id: '2',
        name: 'Trần Bình',
        email: '  Binh@Mail.COM ',
      ),
      _member(
        id: '3',
        name: 'HLV Hiện Tại',
        email: ' HLV@Mail.com ',
      ),
      _member(
        id: '4',
        name: 'Chờ Duyệt',
        email: 'pending@mail.com',
        status: 'pending',
      ),
      _member(
        id: '5',
        name: 'CLB Khác',
        email: 'other@mail.com',
        clubId: 'other',
      ),
    ];

    final eligible = filterCoachMemberCandidates(
      members: members,
      clubId: 'akabane',
      coachEmails: const ['hlv@mail.com'],
    );
    expect(eligible.map((m) => m.id), ['1', '2']);

    final byName = filterCoachMemberCandidates(
      members: members,
      clubId: 'akabane',
      coachEmails: const ['hlv@mail.com'],
      query: 'bình',
    );
    expect(byName.map((m) => m.memberName), ['Trần Bình']);

    final byEmail = filterCoachMemberCandidates(
      members: members,
      clubId: 'akabane',
      coachEmails: const ['hlv@mail.com'],
      query: 'AN@MAIL',
    );
    expect(byEmail.map((m) => m.id), ['1']);
  });

  testWidgets('màn chi tiết CLB 320x568 textScale 1.5 không overflow',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final club = ClubModel(
        id: 'akabane',
        name: 'Câu lạc bộ Karate Akabane khu vực phía bắc Tokyo',
        regionId: 'kanto',
        regionName: 'Kanto',
        coaches: const [
          ClubCoach(
            email: 'hoang.hai.coach.long.email@example.com',
            name: 'Vũ Hoàng Hải Nguyễn Văn',
          ),
          ClubCoach(
            email: 'b.tran.coach.long.email@example.com',
            name: 'Trần Văn B',
          ),
        ],
        coachEmails: const [
          'hoang.hai.coach.long.email@example.com',
          'b.tran.coach.long.email@example.com',
        ],
        createdAt: DateTime(2024, 1, 1),
      );

      final router = GoRouter(
        initialLocation: '/admin/clubs/akabane',
        routes: [
          GoRoute(
            path: '/admin/clubs',
            builder: (context, state) => const SizedBox.shrink(),
          ),
          GoRoute(
            path: '/admin/clubs/:id',
            builder: (context, state) => AdminClubDetailScreen(
              clubId: state.pathParameters['id']!,
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clubByIdProvider.overrideWith(
              (ref, id) => Stream.value(club),
            ),
            allClubMembersStreamProvider.overrideWith(
              (ref) => Stream.value(const <ClubMemberModel>[]),
            ),
            clubCoachInvitesProvider.overrideWith(
              (ref, clubId) => Stream.value(const []),
            ),
          ],
          child: MaterialApp.router(
            theme: appTheme,
            routerConfig: router,
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.5),
                ),
                child: child!,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Đổi'), findsWidgets);
      expect(find.text('Màu CLB'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Huấn luyện viên (2)'),
        80,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Huấn luyện viên (2)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Thêm huấn luyện viên'),
        80,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Thêm huấn luyện viên'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Xoá câu lạc bộ'),
        80,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text('Xoá câu lạc bộ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('chọn thành viên gọi addCoach với email lowercase',
      (tester) async {
    final fake = _FakeClubRepository();
    final members = [
      _member(id: '1', name: 'Nguyễn Văn An', email: 'an@mail.com'),
      _member(id: '2', name: 'Trần Bình', email: '  Binh@Mail.COM '),
      _member(id: '3', name: 'HLV Hiện Tại', email: 'hlv@mail.com'),
      _member(
        id: '4',
        name: 'Chờ Duyệt',
        email: 'pending@mail.com',
        status: 'pending',
      ),
    ];

    await _pumpDetail(
      tester,
      club: _akabaneClub(),
      members: members,
      repository: fake,
    );

    await tester.tap(find.text('Thêm huấn luyện viên'));
    await tester.pumpAndSettle();
    expect(find.text('Chọn từ thành viên CLB'), findsOneWidget);
    expect(find.text('Nhập email'), findsOneWidget);

    await tester.tap(find.text('Chọn từ thành viên CLB'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ListTile, 'Nguyễn Văn An'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Trần Bình'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'HLV Hiện Tại'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Chờ Duyệt'), findsNothing);
    expect(find.text(kCoachVerifiedLoginNote), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'binh');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Trần Bình'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Nguyễn Văn An'), findsNothing);

    await tester.tap(find.text('Trần Bình'));
    await tester.pumpAndSettle();
    expect(
      find.text('Thêm Trần Bình làm HLV của Akabane?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Thêm'));
    await tester.pumpAndSettle();

    expect(fake.addCoachCalls, 1);
    expect(fake.addedClubId, 'akabane');
    expect(fake.addedName, 'Trần Bình');
    expect(fake.addedEmail, 'binh@mail.com');
  });

  testWidgets('không có thành viên đã duyệt thì gợi ý nhập email',
      (tester) async {
    await _pumpDetail(
      tester,
      club: _akabaneClub(),
      members: [
        _member(
          id: '4',
          name: 'Chờ Duyệt',
          email: 'pending@mail.com',
          status: 'pending',
        ),
        _member(id: '3', name: 'HLV Hiện Tại', email: 'hlv@mail.com'),
      ],
    );

    await tester.tap(find.text('Thêm huấn luyện viên'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chọn từ thành viên CLB'));
    await tester.pumpAndSettle();

    expect(find.text('Chưa có thành viên đã duyệt'), findsOneWidget);
    expect(find.text('Có thể mời HLV bằng email.'), findsOneWidget);
  });

  testWidgets('Nhập email vẫn mở form tên và email', (tester) async {
    await _pumpDetail(
      tester,
      club: _akabaneClub(),
      members: const [],
    );

    await tester.tap(find.text('Thêm huấn luyện viên'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhập email'));
    await tester.pumpAndSettle();

    expect(find.text('Tên HLV *'), findsOneWidget);
    expect(find.text('Email (Gmail) *'), findsOneWidget);
    expect(
      find.text('Gửi lời mời. Người được mời xác nhận mới thành HLV.'),
      findsOneWidget,
    );
  });
}
