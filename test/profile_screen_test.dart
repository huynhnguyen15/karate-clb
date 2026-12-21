import 'dart:async';

import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/auth/profile_repository.dart';
import 'package:clb_app/features/auth/profile_screen.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _FailingProfileRepository extends ProfileRepository {
  _FailingProfileRepository(this.gate);

  final Completer<void> gate;

  @override
  Future<void> updateFields(String uid, Map<String, dynamic> fields) async {
    await gate.future;
    throw Exception('save failed');
  }

  @override
  Future<void> updateFullName(String uid, String fullName) async {
    await gate.future;
    throw Exception('save failed');
  }
}

void main() {
  testWidgets('lưu lỗi thì thông báo hiện trong sheet và dữ liệu đã nhập còn nguyên',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final gate = Completer<void>();
    try {
      final router = GoRouter(
        initialLocation: '/profile',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const SizedBox.shrink(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isAdminProvider.overrideWithValue(true),
            isCoachProvider.overrideWithValue(false),
            isMemberProvider.overrideWithValue(false),
            currentUidProvider.overrideWithValue('uid-1'),
            hasPasswordLoginProvider.overrideWithValue(false),
            authStateProvider.overrideWith((ref) => Stream.value(null)),
            userProfileProvider.overrideWith(
              (ref) => Stream.value({
                'role': 'admin',
                'fullName': 'Nguyễn Văn A',
                'email': 'a@example.com',
                'phoneNumber': '09012345678',
                'address': 'Tokyo',
              }),
            ),
            effectiveClubMembershipProvider.overrideWithValue(MyClubMembership.none),
            profileRepositoryProvider.overrideWithValue(
              _FailingProfileRepository(gate),
            ),
          ],
          child: MaterialApp.router(
            theme: appTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Đổi địa chỉ'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Osaka mới');
      await tester.tap(find.text('Lưu'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text,
        'Osaka mới',
      );
      expect(find.widgetWithText(TextFormField, 'Osaka mới'), findsOneWidget);
      expect(find.text('Đổi địa chỉ'), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('Không lưu được. Vui lòng thử lại.'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text,
        'Osaka mới',
      );
      expect(find.widgetWithText(TextFormField, 'Osaka mới'), findsOneWidget);
      expect(find.text('Huỷ'), findsOneWidget);
      expect(find.text('Đổi địa chỉ'), findsOneWidget);
    } finally {
      if (!gate.isCompleted) gate.complete();
      semantics.dispose();
    }
  });

  testWidgets('hồ sơ trống mục đích và thời gian tập hiện Chưa có',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(false),
          isMemberProvider.overrideWithValue(true),
          currentUidProvider.overrideWithValue('uid-1'),
          hasPasswordLoginProvider.overrideWithValue(true),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          userProfileProvider.overrideWith(
            (ref) => Stream.value({
              'role': 'member_user',
              'fullName': 'Nguyễn Văn A',
              'email': 'a@example.com',
              'address': 'Tokyo',
              'visa': 'Kĩ sư',
            }),
          ),
          effectiveClubMembershipProvider
              .overrideWithValue(MyClubMembership.none),
        ],
        child: MaterialApp.router(
          theme: appTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mục đích tập'), findsOneWidget);
    expect(find.text('Đã tập'), findsOneWidget);
    expect(find.text('Chưa có'), findsNWidgets(2));
  });
}
