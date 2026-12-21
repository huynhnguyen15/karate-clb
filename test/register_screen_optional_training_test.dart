import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/registration/register_screen.dart';
import 'package:clb_app/features/registration/registration_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpRegister(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: appTheme,
        home: const RegisterScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'RegisterScreen bỏ trống mục đích và thời gian tập vẫn validate được',
      (tester) async {
    await _pumpRegister(tester);

    expect(find.text('Mục đích tập luyện *'), findsNothing);
    expect(find.text('Thời gian đã tập luyện *'), findsNothing);
    expect(find.text('Chưa chọn'), findsNWidgets(2));

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Họ và tên *'), 'Nguyễn Văn A');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email *'), 'a@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Địa chỉ *'), 'Tokyo');

    final form = tester.state<FormState>(find.byType(Form));
    expect(form.validate(), isTrue);
  });

  testWidgets('RegisterScreen vẫn bắt buộc họ tên, địa chỉ và thời hạn visa',
      (tester) async {
    await _pumpRegister(tester);

    await tester.tap(find.text('Gửi đăng ký'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập họ tên'), findsOneWidget);
    expect(find.text('Vui lòng nhập địa chỉ'), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Họ và tên *'), 'Nguyễn Văn A');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Email *'), 'a@example.com');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Địa chỉ *'), 'Tokyo');
    await tester.tap(find.text('Gửi đăng ký'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng chọn thời hạn visa'), findsOneWidget);
  });

  testWidgets('RegisterScreen chọn lại được Chưa chọn cho thời gian tập',
      (tester) async {
    await _pumpRegister(tester);

    await tester.tap(find.byType(DropdownButtonFormField<TrainingDuration?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chưa từng tập').last);
    await tester.pumpAndSettle();
    expect(find.text('Chưa từng tập'), findsWidgets);

    await tester.tap(find.byType(DropdownButtonFormField<TrainingDuration?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chưa chọn').last);
    await tester.pumpAndSettle();
    expect(find.text('Chưa chọn'), findsWidgets);
  });
}
