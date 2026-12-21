import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/core/theme/app_tokens.dart';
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
import 'package:table_calendar/table_calendar.dart';

SessionModel _sessionOn(DateTime day) {
  return SessionModel(
    id: 's1',
    title: 'Tập chung CLB',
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

Finder _selectedFrameFinder() {
  return find.byWidgetPredicate((widget) {
    if (widget is! Container) return false;
    final decoration = widget.decoration;
    if (decoration is! BoxDecoration) return false;
    final border = decoration.border;
    if (border is! Border) return false;
    return border.top.color == AppTokens.primary && border.top.width == 2;
  });
}

Finder _todayCircleFinder() {
  return find.byWidgetPredicate((widget) {
    if (widget is! Container) return false;
    final decoration = widget.decoration;
    return decoration is BoxDecoration &&
        decoration.color == AppTokens.ink &&
        decoration.shape == BoxShape.circle;
  });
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
    required Size size,
    required List<SessionModel> sessions,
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
          builder: (context, state) => const CalendarScreen(),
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
          isGuestProvider.overrideWithValue(false),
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

  Future<void> expectFullCellSelectedFrame(
    WidgetTester tester, {
    required Size size,
    required double rowHeight,
  }) async {
    final today = sessionDayKey(DateTime.now());
    await pumpCalendar(
      tester,
      size: size,
      sessions: [_sessionOn(today)],
    );

    final frameFinder = _selectedFrameFinder();
    expect(frameFinder, findsOneWidget);
    final frame = tester.getRect(frameFinder);

    expect(
      frame.height,
      greaterThan(rowHeight - 4),
      reason: 'khung chọn phải cao gần hết ô ngày, không co quanh số',
    );
    expect(
      frame.height,
      greaterThan(40),
      reason: 'khung chọn không được co quanh vòng tròn số 32px',
    );

    final calendar = tester.getRect(find.byType(TableCalendar<SessionModel>));
    final expectedCellWidth = calendar.width / 7;
    expect(
      frame.width,
      greaterThan(expectedCellWidth - 6),
      reason: 'khung chọn phải rộng gần hết cột ngày',
    );

    expect(_todayCircleFinder(), findsWidgets);
    final circle = tester.getRect(_todayCircleFinder().first);
    expect(circle.width, 32);
    expect(circle.height, 32);
    expect(frame.contains(circle.center), isTrue);
    expect(frame.inflate(0.5).contains(circle.topLeft), isTrue);
    expect(frame.inflate(0.5).contains(circle.bottomRight), isTrue);

    final chipFinder = find.descendant(
      of: frameFinder,
      matching: find.textContaining('18:30'),
    );
    expect(chipFinder, findsOneWidget);
    final chip = tester.getRect(chipFinder);
    expect(chip.left, greaterThan(frame.left + 2));
    expect(chip.right, lessThan(frame.right - 2));
    expect(chip.top, greaterThan(frame.top + 2));
    expect(chip.bottom, lessThan(frame.bottom - 1));
  }

  testWidgets(
    'điện thoại 375: khung ngày chọn bao trọn ô, không co quanh số',
    (tester) async {
      await expectFullCellSelectedFrame(
        tester,
        size: const Size(375, 812),
        rowHeight: 56,
      );
    },
  );

  testWidgets(
    'web rộng: khung ngày chọn bao trọn ô như lịch cột lớn',
    (tester) async {
      await expectFullCellSelectedFrame(
        tester,
        size: const Size(1200, 900),
        rowHeight: 78,
      );
    },
  );
}
