import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:clb_app/shared/widgets/app_drawer.dart';
import 'package:clb_app/shared/widgets/app_version_label.dart';
import 'package:flutter/material.dart';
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
  }) async {
    tester.view.physicalSize = const Size(320, 568);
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
                textScaler: const TextScaler.linear(1.5),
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
    expect(find.text('Thư viện\nViệt Nhật'), findsOneWidget);
    expect(find.text('Lịch tập luyện'), findsOneWidget);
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
        ],
      );
      expectNoOverflow(tester);
      expect(find.text('KaFINIT'), findsOneWidget);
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
        ],
      );
      expectNoOverflow(tester);
      expect(find.text('KaFINIT'), findsOneWidget);
      expect(find.text('Chưa vào CLB'), findsOneWidget);
      await expectMenuItem(tester, 'Đăng ký vào CLB');
      await expectMenuItem(tester, 'Thông tin cá nhân');
      await expectMenuItem(tester, 'Đăng xuất');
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
        ],
      );
      expectNoOverflow(tester);
      expect(find.text('CLB Karate Tokyo'), findsOneWidget);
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
        ],
      );
      expectNoOverflow(tester);
      expect(find.text('KaFINIT'), findsOneWidget);
      expect(find.text('Quản trị viên'), findsOneWidget);
      await expectMenuItem(tester, 'Quản lý CLB');
      await expectMenuItem(tester, 'Danh sách đăng ký');
      await expectMenuItem(tester, 'Thông tin cá nhân');
      expect(find.text('Admin User'), findsNothing);
      await expectMenuItem(tester, 'Đăng xuất');
    } finally {
      semantics.dispose();
    }
  });

  test('displayVersion bỏ hậu tố -dev', () {
    expect(AppVersionLabel.displayVersion('0.0.1-dev'), '0.0.1');
    expect(AppVersionLabel.displayVersion('0.0.1'), '0.0.1');
  });
}
