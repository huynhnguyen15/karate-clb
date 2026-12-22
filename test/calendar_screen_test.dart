import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/announcements/announcement_provider.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:clb_app/features/groups/group_provider.dart';
import 'package:clb_app/features/schedule/calendar_screen.dart';
import 'package:clb_app/features/schedule/schedule_provider.dart';
import 'package:clb_app/features/schedule/session_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

SessionModel _sessionOn(
  DateTime day, {
  String title = 'Tập chung CLB',
  SessionType type = SessionType.casual,
}) {
  return SessionModel(
    id: title,
    title: title,
    type: type,
    date: DateTime(day.year, day.month, day.day),
    startTime: '18:30',
    endTime: '21:00',
    location: 'Sàn gỗ Kami Nakazato',
    notes: '',
    clubName: 'Akabane',
    clubId: 'akabane',
    clubColorValue: 0xFFC8102E,
    groupIds: const ['all'],
    createdAt: day,
    updatedAt: day,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('vi_VN', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpCalendar(
    WidgetTester tester, {
    required List<SessionModel> sessions,
    bool guest = true,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const CalendarScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const Scaffold(body: Text('login')),
        ),
        GoRoute(
          path: '/session/new',
          builder: (context, state) => const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/club/join',
          builder: (context, state) => const SizedBox.shrink(),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionsStreamProvider.overrideWith(
            (ref) => Stream.value(sessions),
          ),
          clubsStreamProvider.overrideWith(
            (ref) => Stream.value([
              ClubModel(
                id: 'akabane',
                name: 'Akabane',
                regionId: 'kanto',
                regionName: 'Kanto',
                coaches: const [],
                coachEmails: const [],
                createdAt: DateTime(2024, 1, 1),
              ),
            ]),
          ),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
          userProfileProvider.overrideWith((ref) => Stream.value(null)),
          isGuestProvider.overrideWithValue(guest),
          isAdminProvider.overrideWithValue(false),
          isCoachProvider.overrideWithValue(false),
          isMemberProvider.overrideWithValue(false),
          effectiveClubMembershipProvider.overrideWithValue(
            MyClubMembership.none,
          ),
          myPendingCoachInvitesProvider.overrideWith(
            (ref) => Stream.value(const []),
          ),
          groupsStreamProvider.overrideWith((ref) => Stream.value(const [])),
          currentUserGroupIdsProvider.overrideWithValue(const <String>{}),
          filteredAnnouncementsProvider.overrideWithValue(const []),
        ],
        child: MaterialApp.router(
          theme: appTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('khách mở lịch thấy buổi tập và giờ trên ô ngày', (tester) async {
    final today = sessionDayKey(DateTime.now());
    await pumpCalendar(tester, sessions: [_sessionOn(today)]);

    expect(find.text('Lịch tập'), findsOneWidget);
    expect(find.text('18:30'), findsWidgets);
    expect(find.text('Tập chung CLB'), findsOneWidget);
    expect(
      find.text('Đăng nhập để xem lịch nhóm và đăng ký vào CLB'),
      findsOneWidget,
    );
    expect(find.text('Đăng nhập'), findsWidgets);
  });

  testWidgets('ô ngày có buổi tập hiện giờ bắt đầu', (tester) async {
    final day = sessionDayKey(DateTime.now());
    await pumpCalendar(
      tester,
      sessions: [_sessionOn(day)],
      guest: false,
    );

    expect(find.text('18:30'), findsWidgets);
    expect(find.text('Akabane'), findsWidgets);
  });

  testWidgets('hai mục Phong trào và Thi đấu lọc đúng buổi', (tester) async {
    final day = sessionDayKey(DateTime.now());
    await pumpCalendar(
      tester,
      sessions: [
        _sessionOn(day, title: 'Buổi A'),
        _sessionOn(day, title: 'Buổi B', type: SessionType.competition),
      ],
    );

    expect(find.text('Buổi A'), findsOneWidget);
    expect(find.text('Buổi B'), findsNothing);

    await tester.tap(find.text('Thi đấu'));
    await tester.pumpAndSettle();
    expect(find.text('Buổi A'), findsNothing);
    expect(find.text('Buổi B'), findsOneWidget);

    await tester.tap(find.text('Phong trào'));
    await tester.pumpAndSettle();
    expect(find.text('Buổi A'), findsOneWidget);
    expect(find.text('Buổi B'), findsNothing);
  });

  test('type lưu và đọc lại đúng, buổi cũ suy từ tên', () {
    final day = DateTime(2026, 12, 27);
    for (final type in SessionType.values) {
      final saved = _sessionOn(day, type: type).toFirestore();
      expect(
        SessionType.fromFirestore(saved['type'] as String?, title: 'x'),
        type,
      );
    }
    expect(
      SessionType.fromFirestore(null, title: 'Phong trào'),
      SessionType.casual,
    );
    expect(
      SessionType.fromFirestore(null, title: 'Tập Thi Đấu'),
      SessionType.competition,
    );
    expect(
      SessionType.fromFirestore('phong_trao', title: 'Thi đấu'),
      SessionType.casual,
    );
  });
}
