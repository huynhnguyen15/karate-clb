import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:clb_app/features/schedule/schedule_provider.dart';
import 'package:clb_app/features/schedule/schedule_repository.dart';
import 'package:clb_app/features/schedule/session_detail_sheet.dart';
import 'package:clb_app/features/schedule/session_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

final _session = SessionModel(
  id: 'session-42',
  title: 'Tập chung CLB',
  date: DateTime(2026, 12, 22),
  startTime: '18:30',
  endTime: '21:00',
  location: 'Sàn gỗ Kami Nakazato',
  notes: '',
  clubName: 'Akabane',
  clubId: 'akabane',
  clubColorValue: 0xFFC8102E,
  groupIds: const ['all'],
  createdAt: DateTime(2026, 12, 1),
  updatedAt: DateTime(2026, 12, 1),
);

class _FakeScheduleRepository implements ScheduleRepository {
  String? deletedId;
  int deleteCalls = 0;

  @override
  Future<void> deleteSession(String id) async {
    deleteCalls++;
    deletedId = id;
  }

  @override
  Stream<List<SessionModel>> sessionsStream() => Stream.value(const []);

  @override
  Future<void> addSession(SessionModel session) async {}

  @override
  Future<void> updateSession(SessionModel session) async {}
}

class _SheetHost extends StatelessWidget {
  const _SheetHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => SessionDetailSheet(session: _session),
            );
          },
          child: const Text('open-sheet'),
        ),
      ),
    );
  }
}

Future<void> _pumpShell(
  WidgetTester tester, {
  required _FakeScheduleRepository repository,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => navigationShell,
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const _SheetHost(),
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
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isAdminProvider.overrideWithValue(true),
        isCoachProvider.overrideWithValue(false),
        currentUserClubIdProvider.overrideWithValue('akabane'),
        currentUserClubNameProvider.overrideWithValue('Akabane'),
        scheduleRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(
        theme: appTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openDeleteDialog(WidgetTester tester) async {
  await tester.tap(find.text('open-sheet'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Xóa'));
  await tester.pumpAndSettle();
  expect(find.text('Xóa buổi tập?'), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('vi', null);
  });

  testWidgets('xác nhận Xóa đóng hộp thoại và gọi deleteSession đúng id',
      (tester) async {
    final repository = _FakeScheduleRepository();
    await _pumpShell(tester, repository: repository);
    await _openDeleteDialog(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Xóa'),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 1);
    expect(repository.deletedId, 'session-42');
    expect(find.text('Xóa buổi tập?'), findsNothing);
  });

  testWidgets('bấm Hủy không gọi deleteSession', (tester) async {
    final repository = _FakeScheduleRepository();
    await _pumpShell(tester, repository: repository);
    await _openDeleteDialog(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Hủy'),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 0);
    expect(repository.deletedId, isNull);
    expect(find.text('Xóa buổi tập?'), findsNothing);
  });
}
