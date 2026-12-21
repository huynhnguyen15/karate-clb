import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/shared/widgets/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  Future<void> pumpShell(
    WidgetTester tester, {
    required List<Override> overrides,
    String location = '/',
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: location,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return AppShell(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) =>
                      const Scaffold(body: Text('man-lich')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/announcements',
                  builder: (context, state) =>
                      const Scaffold(body: Text('man-thong-bao')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (context, state) =>
                      const Scaffold(body: Text('man-toi')),
                ),
                GoRoute(
                  path: '/login',
                  builder: (context, state) =>
                      const Scaffold(body: Text('man-dang-nhap')),
                ),
              ],
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp.router(
          theme: appTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tab dưới khách hiện Lịch / Thông báo / Đăng nhập',
      (tester) async {
    await pumpShell(
      tester,
      overrides: [
        isGuestProvider.overrideWithValue(true),
      ],
    );

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Lịch'), findsOneWidget);
    expect(find.text('Thông báo'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Tôi'), findsNothing);
    expect(find.text('man-lich'), findsOneWidget);

    await tester.tap(find.text('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.text('man-dang-nhap'), findsOneWidget);
  });

  testWidgets('tab dưới thành viên hiện Lịch / Thông báo / Tôi',
      (tester) async {
    await pumpShell(
      tester,
      overrides: [
        isGuestProvider.overrideWithValue(false),
      ],
    );

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Lịch'), findsOneWidget);
    expect(find.text('Thông báo'), findsOneWidget);
    expect(find.text('Tôi'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsNothing);

    await tester.tap(find.text('Tôi'));
    await tester.pumpAndSettle();
    expect(find.text('man-toi'), findsOneWidget);
  });

  testWidgets('tab dưới HLV vẫn hiện 3 mục Lịch / Thông báo / Tôi',
      (tester) async {
    await pumpShell(
      tester,
      overrides: [
        isGuestProvider.overrideWithValue(false),
      ],
    );

    expect(find.text('Lịch'), findsOneWidget);
    expect(find.text('Thông báo'), findsOneWidget);
    expect(find.text('Tôi'), findsOneWidget);
  });

  testWidgets('màn rộng 1000 không hiện tab dưới', (tester) async {
    await pumpShell(
      tester,
      size: const Size(1000, 800),
      overrides: [
        isGuestProvider.overrideWithValue(true),
      ],
    );

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('man-lich'), findsOneWidget);
  });
}
