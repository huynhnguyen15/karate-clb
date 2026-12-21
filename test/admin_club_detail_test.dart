import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/clubs/admin_club_detail_screen.dart';
import 'package:clb_app/features/clubs/club_member_model.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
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
}
