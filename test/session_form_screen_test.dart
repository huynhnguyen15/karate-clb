import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/clubs/club_model.dart';
import 'package:clb_app/features/clubs/club_provider.dart';
import 'package:clb_app/features/groups/group_provider.dart';
import 'package:clb_app/features/schedule/session_form_screen.dart';
import 'package:clb_app/features/schedule/session_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

ClubModel _club({
  required String id,
  required String name,
  int? colorValue,
}) {
  return ClubModel(
    id: id,
    name: name,
    regionId: 'kanto',
    regionName: 'Kanto',
    coaches: const [],
    coachEmails: const [],
    colorValue: colorValue,
    createdAt: DateTime(2024, 1, 1),
  );
}

final _akabane = _club(id: 'akabane', name: 'Akabane', colorValue: 0xFFC8102E);
final _shinjuku = _club(id: 'shinjuku', name: 'Shinjuku', colorValue: 0xFF1E88E5);

Future<void> _pumpForm(
  WidgetTester tester, {
  required bool isAdmin,
  required bool isCoach,
  required List<ClubModel> allClubs,
  List<ClubModel> coachClubs = const [],
  SessionModel? session,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    initialLocation: '/session/new',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: '/session/new',
        builder: (context, state) => SessionFormScreen(session: session),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isAdminProvider.overrideWithValue(isAdmin),
        isCoachProvider.overrideWithValue(isCoach),
        clubsStreamProvider.overrideWith((ref) => Stream.value(allClubs)),
        coachClubsProvider.overrideWithValue(coachClubs),
        groupsStreamProvider.overrideWith((ref) => Stream.value(const [])),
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
  testWidgets('form buổi tập hiện dropdown Câu lạc bộ, không còn Tên CLB',
      (tester) async {
    await _pumpForm(
      tester,
      isAdmin: true,
      isCoach: false,
      allClubs: [_akabane, _shinjuku],
    );

    expect(find.text('Câu lạc bộ *'), findsOneWidget);
    expect(find.text('Tên CLB *'), findsNothing);
    expect(find.text('Màu CLB'), findsNothing);
    expect(find.byKey(const ValueKey('session-club-dropdown')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('session-club-dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Akabane'), findsWidgets);
    expect(find.text('Shinjuku'), findsWidgets);
  });

  testWidgets('HLV 1 CLB thì dropdown bị khoá và chọn sẵn', (tester) async {
    await _pumpForm(
      tester,
      isAdmin: false,
      isCoach: true,
      allClubs: [_akabane, _shinjuku],
      coachClubs: [_akabane],
    );

    expect(find.text('Câu lạc bộ *'), findsOneWidget);
    expect(find.text('Akabane'), findsOneWidget);
    expect(find.text('Shinjuku'), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    final dropdown = tester.widget<DropdownButtonFormField<String>>(
      find.byKey(const ValueKey('session-club-dropdown')),
    );
    expect(dropdown.onChanged, isNull);
    final field = tester.state<FormFieldState<String>>(
      find.byKey(const ValueKey('session-club-dropdown')),
    );
    expect(field.value, 'akabane');
  });

  testWidgets('sửa buổi cũ không có clubId thì dropdown để trống',
      (tester) async {
    final session = SessionModel(
      id: 's1',
      title: 'Tập cũ',
      type: SessionType.competition,
      date: DateTime(2026, 4, 1),
      startTime: '18:30',
      endTime: '21:00',
      location: 'Sàn gỗ',
      notes: '',
      clubName: 'Akabane',
      clubColorValue: 0xFFC8102E,
      groupIds: const ['all'],
      createdAt: DateTime(2026, 4, 1),
      updatedAt: DateTime(2026, 4, 1),
    );

    await _pumpForm(
      tester,
      isAdmin: true,
      isCoach: false,
      allClubs: [_akabane, _shinjuku],
      session: session,
    );

    final field = tester.state<FormFieldState<String>>(
      find.byKey(const ValueKey('session-club-dropdown')),
    );
    expect(field.value, isNull);
    final typeField = tester.state<FormFieldState<SessionType>>(
      find.byKey(const ValueKey('session-type-dropdown')),
    );
    expect(typeField.value, SessionType.competition);

    await tester.tap(find.text('Cập nhật'));
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng chọn câu lạc bộ'), findsOneWidget);
  });
}
