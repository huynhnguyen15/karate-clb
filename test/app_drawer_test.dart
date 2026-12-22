import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/clubs/club_member_model.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:clb_app/shared/widgets/app_drawer.dart';
import 'package:clb_app/shared/widgets/app_version_label.dart';
import 'package:clb_app/shared/widgets/club_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'KaFINIT',
      packageName: 'com.example.clb_app',
      version: '0.0.1-dev',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  Future<void> pumpDrawer(
    WidgetTester tester, {
    required List<Override> overrides,
    Size size = const Size(320, 568),
    double textScale = 1.5,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            drawer: const AppDrawer(),
            body: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/announcements',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/club/join',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/groups/pick',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/admin/clubs',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/admin/groups',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/admin/club-members',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/admin/registrations',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/coach/groups',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/coach/members',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/coach/registrations',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/logged-out',
          builder: (context, state) => const SizedBox.shrink(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp.router(
          theme: appTheme,
          routerConfig: router,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: child!,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
  }

  void expectNoOverflow(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Thư Viện Nhỏ Việt Nhật'), findsOneWidget);
    expect(find.text('Thư viện nhỏ Việt Nhật'), findsOneWidget);
    expect(find.text('Lịch tập'), findsOneWidget);
    expect(find.text('KAVIJA'), findsOneWidget);
    expect(find.byType(ClubLogo), findsNothing);
    expect(find.text('KaFINIT'), findsNothing);
    expect(find.text('Quản trị viên'), findsNothing);
    expect(find.text('Huấn luyện viên'), findsNothing);
    expect(find.byTooltip('Đóng menu'), findsOneWidget);
  }

  void expectCloseButtonOnRight(WidgetTester tester) {
    final drawerRight = tester.getRect(find.byType(Drawer)).right;
    final closeRight = tester.getRect(find.byTooltip('Đóng menu')).right;
    expect(closeRight, closeTo(drawerRight, 8));
  }

  void expectRoundedDrawer(WidgetTester tester, {required double width}) {
    final drawer = tester.widget<Drawer>(find.byType(Drawer));
    expect(
      drawer.shape,
      const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
    );
    expect(tester.getSize(find.byType(Drawer)).width, width);
  }

  Future<void> expectMenuItem(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      80,
      scrollable: find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text(text), findsOneWidget);
    expect(tester.takeException(), isNull);
  }

  void expectLogoutFullyVisible(WidgetTester tester) {
    final finder = find.text('Đăng xuất');
    expect(finder, findsOneWidget);
    final text = tester.widget<Text>(finder);
    expect(text.data, 'Đăng xuất');
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    expect(text.maxLines, isNull);

    final paragraph = tester.renderObject<RenderParagraph>(finder);
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(
      paragraph.size.width,
      greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5),
    );

    final drawerRect = tester.getRect(find.byType(AppDrawer));
    final logoutRect = tester.getRect(finder);
    expect(logoutRect.left, greaterThanOrEqualTo(drawerRect.left));
    expect(logoutRect.right, lessThanOrEqualTo(drawerRect.right));
    expect(tester.takeException(), isNull);
  }

  Future<void> pumpPersistentDrawer(
    WidgetTester tester, {
    required List<Override> overrides,
    Size size = const Size(1000, 800),
    double textScale = 1.5,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            body: Row(
              children: [
                AppDrawer(persistent: true),
                Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp.router(
          theme: appTheme,
          routerConfig: router,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: child!,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menu khách 320x568 không overflow', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpDrawer(
        tester,
        overrides: [
          isGuestProvider.overrideWithValue(true),
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(false),
          isMemberProvider.overrideWithValue(false),
          userProfileProvider.overrideWith((ref) => Stream.value(null)),
          effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
          roleReadyProvider.overrideWithValue(true),
        ],
      );
      expectNoOverflow(tester);
      expectCloseButtonOnRight(tester);
      expectRoundedDrawer(tester, width: 292);
      expect(find.text('Chưa vào CLB'), findsNothing);
      await expectMenuItem(tester, 'Đăng nhập / Đăng ký');
      expect(find.text('Đăng xuất'), findsNothing);
      expect(find.text('Thông tin cá nhân'), findsNothing);
      expect(find.text('0.0.1'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('menu thành viên chưa vào CLB 320x568 không overflow',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpDrawer(
        tester,
        overrides: [
          isGuestProvider.overrideWithValue(false),
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(false),
          isMemberProvider.overrideWithValue(true),
          userProfileProvider.overrideWith(
            (ref) => Stream.value({
              'role': 'member_user',
              'fullName': 'Nguyễn Văn A',
            }),
          ),
          effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
          roleReadyProvider.overrideWithValue(true),
        ],
      );
      expectNoOverflow(tester);
      expectCloseButtonOnRight(tester);
      expectRoundedDrawer(tester, width: 292);
      expect(find.text('Chưa vào CLB'), findsOneWidget);
      await expectMenuItem(tester, 'Đăng ký vào CLB');
      await expectMenuItem(tester, 'Thông tin cá nhân');
      await expectMenuItem(tester, 'Đăng xuất');
      expectLogoutFullyVisible(tester);
      expect(find.text('Nguyễn Văn A'), findsNothing);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('menu thành viên đã vào CLB 320x568 không overflow',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpDrawer(
        tester,
        overrides: [
          isGuestProvider.overrideWithValue(false),
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(false),
          isMemberProvider.overrideWithValue(true),
          userProfileProvider.overrideWith(
            (ref) => Stream.value({
              'role': 'member_user',
              'fullName': 'Nguyễn Văn A',
              'clubName': 'CLB Karate Tokyo',
              'clubId': 'tokyo',
            }),
          ),
          effectiveClubMembershipProvider.overrideWithValue(
            const MyClubMembership(
              status: ClubMembershipStatus.active,
              clubName: 'CLB Karate Tokyo',
            ),
          ),
          roleReadyProvider.overrideWithValue(true),
        ],
      );
      expectNoOverflow(tester);
      expectCloseButtonOnRight(tester);
      expectRoundedDrawer(tester, width: 292);
      expect(find.text('CLB Karate Tokyo'), findsOneWidget);
      expect(find.text('Chưa vào CLB'), findsNothing);
      await expectMenuItem(tester, 'Nhóm của tôi');
      expect(find.text('Đăng ký vào CLB'), findsNothing);
      await expectMenuItem(tester, 'Thông tin cá nhân');
      await expectMenuItem(tester, 'Đăng xuất');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('menu admin 320x568 không overflow', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpDrawer(
        tester,
        overrides: [
          isGuestProvider.overrideWithValue(false),
          isAdminProvider.overrideWithValue(true),
          isCoachProvider.overrideWithValue(false),
          isMemberProvider.overrideWithValue(false),
          userProfileProvider.overrideWith(
            (ref) => Stream.value({
              'role': 'admin',
              'fullName': 'Admin User',
            }),
          ),
          effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
          roleReadyProvider.overrideWithValue(true),
          allClubMembersStreamProvider.overrideWith(
            (ref) => Stream.value(const <ClubMemberModel>[]),
          ),
        ],
      );
      expectNoOverflow(tester);
      expectCloseButtonOnRight(tester);
      expectRoundedDrawer(tester, width: 292);
      await expectMenuItem(tester, 'Quản lý CLB');
      await expectMenuItem(tester, 'Duyệt đăng ký');
      await expectMenuItem(tester, 'Thông tin cá nhân');
      expect(find.text('Admin User'), findsNothing);
      await expectMenuItem(tester, 'Đăng xuất');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('menu thành viên chờ duyệt tên CLB dài 320x568 không overflow',
      (tester) async {
    const longClubName =
        'Câu lạc bộ Karate cộng đồng người Việt tại khu vực Tokyo và vùng phụ cận';
    final semantics = tester.ensureSemantics();
    try {
      await pumpDrawer(
        tester,
        overrides: [
          isGuestProvider.overrideWithValue(false),
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(false),
          isMemberProvider.overrideWithValue(true),
          userProfileProvider.overrideWith(
            (ref) => Stream.value({
              'role': 'member_user',
              'fullName': 'Nguyễn Văn A',
            }),
          ),
          effectiveClubMembershipProvider.overrideWithValue(
            const MyClubMembership(
              status: ClubMembershipStatus.pending,
              clubName: longClubName,
            ),
          ),
          roleReadyProvider.overrideWithValue(true),
        ],
      );
      expectNoOverflow(tester);
      expectCloseButtonOnRight(tester);
      expectRoundedDrawer(tester, width: 292);
      expect(find.text('Chờ duyệt: $longClubName'), findsOneWidget);
      final chipRect = tester.getRect(find.text('Chờ duyệt: $longClubName'));
      final drawerRect = tester.getRect(find.byType(Drawer));
      expect(chipRect.left, greaterThanOrEqualTo(drawerRect.left));
      expect(chipRect.right, lessThanOrEqualTo(drawerRect.right));
      await expectMenuItem(tester, 'Thông tin cá nhân');
      await expectMenuItem(tester, 'Đăng xuất');
    } finally {
      semantics.dispose();
    }
  });

  ClubModel clubFixture({
    required String id,
    required String name,
    String regionName = 'Kanto',
  }) {
    return ClubModel(
      id: id,
      name: name,
      regionId: 'kanto',
      regionName: regionName,
      coaches: const [ClubCoach(email: 'hlv@example.com', name: 'HLV User')],
      coachEmails: const ['hlv@example.com'],
      createdAt: DateTime(2024, 1, 1),
    );
  }

  testWidgets('menu HLV 1 CLB 320x568 không overflow', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final club = clubFixture(id: 'tokyo', name: 'Akabane');
      await pumpDrawer(
        tester,
        overrides: [
          isGuestProvider.overrideWithValue(false),
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(true),
          isMemberProvider.overrideWithValue(false),
          userProfileProvider.overrideWith(
            (ref) => Stream.value({
              'role': 'member_user',
              'fullName': 'HLV User',
            }),
          ),
          effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
          roleReadyProvider.overrideWithValue(true),
          coachClubsProvider.overrideWithValue([club]),
          selectedCoachClubProvider.overrideWithValue(club),
          clubMembersStreamProvider.overrideWith(
            (ref, clubId) => Stream.value(const <ClubMemberModel>[]),
          ),
        ],
      );
      expectNoOverflow(tester);
      expectCloseButtonOnRight(tester);
      expectRoundedDrawer(tester, width: 292);
      expect(find.textContaining('CLB:'), findsNothing);
      await expectMenuItem(tester, 'Nhóm của tôi');
      await expectMenuItem(tester, 'Nhóm tập');
      await expectMenuItem(tester, 'Thành viên');
      await expectMenuItem(tester, 'Duyệt đăng ký');
      await expectMenuItem(tester, 'Thông tin cá nhân');
      await expectMenuItem(tester, 'Đăng xuất');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('menu HLV 2 CLB hiện ô chọn CLB', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final akabane = clubFixture(id: 'akabane', name: 'Akabane');
      final shinjuku = clubFixture(id: 'shinjuku', name: 'Shinjuku');
      await pumpDrawer(
        tester,
        overrides: [
          isGuestProvider.overrideWithValue(false),
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(true),
          isMemberProvider.overrideWithValue(false),
          userProfileProvider.overrideWith(
            (ref) => Stream.value({
              'role': 'member_user',
              'fullName': 'HLV User',
            }),
          ),
          effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
          roleReadyProvider.overrideWithValue(true),
          coachClubsProvider.overrideWithValue([akabane, shinjuku]),
          selectedCoachClubProvider.overrideWithValue(akabane),
          clubMembersStreamProvider.overrideWith(
            (ref, clubId) => Stream.value(const <ClubMemberModel>[]),
          ),
        ],
      );
      expectNoOverflow(tester);
      expectCloseButtonOnRight(tester);
      expectRoundedDrawer(tester, width: 292);
      await expectMenuItem(tester, 'CLB: Akabane');
      final picker = tester.widget<Material>(
        find.ancestor(
          of: find.text('CLB: Akabane'),
          matching: find.byType(Material),
        ).first,
      );
      expect(picker.color, AppTokens.paper);
      expect(
        picker.shape,
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTokens.line),
        ),
      );
      await expectMenuItem(tester, 'Nhóm của tôi');
      await expectMenuItem(tester, 'Đăng xuất');
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('menu admin hiện badge số đăng ký pending', (tester) async {
    await pumpDrawer(
      tester,
      textScale: 1,
      overrides: [
        isGuestProvider.overrideWithValue(false),
        isAdminProvider.overrideWithValue(true),
        isCoachProvider.overrideWithValue(false),
        isMemberProvider.overrideWithValue(false),
        userProfileProvider.overrideWith(
          (ref) => Stream.value({
            'role': 'admin',
            'fullName': 'Admin User',
          }),
        ),
        effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
        roleReadyProvider.overrideWithValue(true),
        allClubMembersStreamProvider.overrideWith(
          (ref) => Stream.value([
            ClubMemberModel(
              id: '1',
              clubId: 'akabane',
              clubName: 'Akabane',
              regionId: 'kanto',
              regionName: 'Kanto',
              userId: 'u1',
              memberName: 'A',
              memberEmail: 'a@example.com',
              status: 'pending',
              joinedAt: DateTime(2026, 12, 1),
            ),
            ClubMemberModel(
              id: '2',
              clubId: 'akabane',
              clubName: 'Akabane',
              regionId: 'kanto',
              regionName: 'Kanto',
              userId: 'u2',
              memberName: 'B',
              memberEmail: 'b@example.com',
              status: 'pending',
              joinedAt: DateTime(2026, 12, 2),
            ),
          ]),
        ),
      ],
    );
    await expectMenuItem(tester, 'Duyệt đăng ký');
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('đầu menu nền trắng, viền dưới, không vòng tròn đỏ',
      (tester) async {
    await pumpDrawer(
      tester,
      textScale: 1,
      overrides: [
        isGuestProvider.overrideWithValue(true),
        isAdminProvider.overrideWithValue(false),
        isCoachProvider.overrideWithValue(false),
        isMemberProvider.overrideWithValue(false),
        userProfileProvider.overrideWith((ref) => Stream.value(null)),
        effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
        roleReadyProvider.overrideWithValue(true),
      ],
    );

    final header = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(DecoratedBox),
      ),
    ).firstWhere((box) {
      final decoration = box.decoration;
      return decoration is BoxDecoration &&
          decoration.color == AppTokens.card &&
          decoration.border?.bottom.color == AppTokens.line;
    });
    expect(header.decoration, isA<BoxDecoration>());

    expect(
      find.descendant(
        of: find.byType(Drawer),
        matching: find.byWidgetPredicate((widget) {
          if (widget is! Container) return false;
          final decoration = widget.decoration;
          return decoration is BoxDecoration &&
              decoration.shape == BoxShape.circle &&
              decoration.color == AppTokens.primary;
        }),
      ),
      findsNothing,
    );
    final title = tester.widget<Text>(find.text('KAVIJA'));
    expect(title.style?.color, AppTokens.ink);
    expect(title.style?.fontSize, 18);
    expect(title.style?.fontWeight, FontWeight.w800);
    expect(find.byType(ClubLogo), findsNothing);
    expect(find.text('Karatedo Akabane'), findsOneWidget);
  });

  testWidgets('chân menu hiện đủ chữ Đăng xuất ở 320px textScale 1.5',
      (tester) async {
    await pumpDrawer(
      tester,
      size: const Size(320, 568),
      textScale: 1.5,
      overrides: [
        isGuestProvider.overrideWithValue(false),
        isAdminProvider.overrideWithValue(false),
        isCoachProvider.overrideWithValue(false),
        isMemberProvider.overrideWithValue(true),
        userProfileProvider.overrideWith(
          (ref) => Stream.value({
            'role': 'member_user',
            'fullName': 'Nguyễn Văn A',
          }),
        ),
        effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
        roleReadyProvider.overrideWithValue(true),
      ],
    );
    expectLogoutFullyVisible(tester);
    expect(find.text('0.0.1'), findsOneWidget);
    final logoutRight = tester.getRect(find.text('Đăng xuất')).right;
    final versionLeft = tester.getRect(find.text('0.0.1')).left;
    expect(versionLeft, greaterThan(logoutRight));
  });

  testWidgets('cột trái web hiện tên chữ, không logo, đủ chữ Đăng xuất',
      (tester) async {
    await pumpPersistentDrawer(
      tester,
      overrides: [
        isGuestProvider.overrideWithValue(false),
        isAdminProvider.overrideWithValue(false),
        isCoachProvider.overrideWithValue(false),
        isMemberProvider.overrideWithValue(true),
        userProfileProvider.overrideWith(
          (ref) => Stream.value({
            'role': 'member_user',
            'fullName': 'Nguyễn Văn A',
          }),
        ),
        effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
        roleReadyProvider.overrideWithValue(true),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(ClubLogo), findsNothing);
    expect(find.text('KAVIJA'), findsOneWidget);
    expect(tester.widget<Text>(find.text('KAVIJA')).style?.fontSize, 18);
    expect(find.byTooltip('Đóng menu'), findsNothing);
    expect(tester.getSize(find.byType(AppDrawer)).width, 250);
    expectLogoutFullyVisible(tester);
    expect(find.text('0.0.1'), findsOneWidget);
  });

  testWidgets('drawer rộng tối đa 292 trên màn 1000', (tester) async {
    await pumpDrawer(
      tester,
      size: const Size(1000, 800),
      textScale: 1,
      overrides: [
        isGuestProvider.overrideWithValue(true),
        isAdminProvider.overrideWithValue(false),
        isCoachProvider.overrideWithValue(false),
        isMemberProvider.overrideWithValue(false),
        userProfileProvider.overrideWith((ref) => Stream.value(null)),
        effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
      ],
    );
    expectRoundedDrawer(tester, width: 292);
    expect(tester.takeException(), isNull);
  });

  test('displayVersion bỏ hậu tố -dev', () {
    expect(AppVersionLabel.displayVersion('0.0.1-dev'), '0.0.1');
    expect(AppVersionLabel.displayVersion('0.0.1'), '0.0.1');
  });
}
