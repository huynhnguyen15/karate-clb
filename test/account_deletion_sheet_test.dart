import 'dart:async';

import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/account_deletion.dart';
import 'package:clb_app/features/auth/account_deletion_sheet.dart';
import 'package:clb_app/features/auth/auth_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _SheetHost extends ConsumerWidget {
  const _SheetHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: TextButton(
        onPressed: () => showAccountDeletionSheet(
          context: context,
          ref: ref,
          isCoach: false,
        ),
        child: const Text('open'),
      ),
    );
  }
}

Future<ProviderContainer> _pumpHost(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  late ProviderContainer container;
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) {
          container = ProviderScope.containerOf(context);
          return const _SheetHost();
        },
      ),
      GoRoute(
        path: '/logged-out',
        builder: (context, state) => const Scaffold(
          body: Text('logged-out'),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUidProvider.overrideWithValue('uid-1'),
        hasPasswordLoginProvider.overrideWithValue(true),
        hasGoogleLoginProvider.overrideWithValue(false),
        ...overrides,
      ],
      child: MaterialApp.router(
        theme: appTheme,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('đóng sheet thì cờ xoá không kẹt', (tester) async {
    final container = await _pumpHost(tester);
    container.read(accountDeletionInProgressProvider.notifier).state = true;

    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountDeletionSheet), findsNothing);
    expect(container.read(accountDeletionInProgressProvider), isFalse);
  });

  testWidgets('lỗi mạng trên sheet hiện thông báo mạng', (tester) async {
    await _pumpHost(
      tester,
      overrides: [
        accountDeletionActionsOverrideProvider.overrideWithValue(
          AccountDeletionActions(
            reauthenticate: () async {
              throw FirebaseAuthException(code: 'network-request-failed');
            },
            removeUidFromGroups: (_) async {},
            deleteOwnClubMembers: (_) async {},
            deleteUserProfile: (_) async {},
            deleteAuthUser: () async {},
          ),
        ),
      ],
    );

    await tester.enterText(find.byType(TextField), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Xoá tài khoản'));
    await tester.pumpAndSettle();

    expect(find.text('Mất kết nối mạng. Vui lòng thử lại.'), findsOneWidget);
    expect(
      find.text('Xác thực lại không thành công. Kiểm tra mật khẩu rồi thử lại.'),
      findsNothing,
    );
  });

  testWidgets('xoá xong thì hạ cờ và sang /logged-out', (tester) async {
    final container = await _pumpHost(
      tester,
      overrides: [
        accountDeletionActionsOverrideProvider.overrideWithValue(
          AccountDeletionActions(
            reauthenticate: () async {},
            removeUidFromGroups: (_) async {},
            deleteOwnClubMembers: (_) async {},
            deleteUserProfile: (_) async {},
            deleteAuthUser: () async {},
          ),
        ),
      ],
    );

    await tester.enterText(find.byType(TextField), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Xoá tài khoản'));
    await tester.pumpAndSettle();

    expect(find.text('logged-out'), findsOneWidget);
    expect(container.read(accountDeletionInProgressProvider), isFalse);
    expect(container.read(accountDeletionHoldProfileProvider), isFalse);
  });

  testWidgets('đang xoá thì không đóng sheet bằng nút Huỷ', (tester) async {
    final gate = Completer<void>();
    await _pumpHost(
      tester,
      overrides: [
        accountDeletionActionsOverrideProvider.overrideWithValue(
          AccountDeletionActions(
            reauthenticate: () => gate.future,
            removeUidFromGroups: (_) async {},
            deleteOwnClubMembers: (_) async {},
            deleteUserProfile: (_) async {},
            deleteAuthUser: () async {},
          ),
        ),
      ],
    );

    await tester.enterText(find.byType(TextField), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Xoá tài khoản'));
    await tester.pump();

    final cancel = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Huỷ'),
    );
    expect(cancel.onPressed, isNull);

    gate.complete();
    await tester.pumpAndSettle();
  });
}
