import 'package:clb_app/core/theme/app_theme.dart';
import 'package:clb_app/features/auth/account_profile_form.dart';
import 'package:clb_app/features/guest/guest_user_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FormHost extends StatefulWidget {
  const _FormHost();

  @override
  State<_FormHost> createState() => _FormHostState();
}

class _FormHostState extends State<_FormHost> {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  String? visa;
  DateTime? visaExpiredDate = DateTime(2028, 3, 31);
  GuestTrainingPurpose? purpose;
  GuestTrainingExperience? experience;
  bool submitted = false;
  String? visaDateError;

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    addressCtrl.dispose();
    super.dispose();
  }

  void submit() {
    final valid = formKey.currentState!.validate();
    setState(() {
      visaDateError =
          visaExpiredDate == null ? 'Vui lòng chọn thời hạn visa' : null;
    });
    if (!valid || visaExpiredDate == null || visa == null) return;
    setState(() => submitted = true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: appTheme,
      home: Scaffold(
        body: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AccountProfileFormFields(
                nameCtrl: nameCtrl,
                emailCtrl: emailCtrl,
                phoneCtrl: phoneCtrl,
                addressCtrl: addressCtrl,
                selectedVisa: visa,
                visaExpiredDate: visaExpiredDate,
                purpose: purpose,
                experience: experience,
                onVisaChanged: (v) => setState(() => visa = v),
                onPickVisaDate: () {},
                onPurposeChanged: (v) => setState(() => purpose = v),
                onExperienceChanged: (v) => setState(() => experience = v),
              ),
              if (visaDateError != null) Text(visaDateError!),
              FilledButton(
                onPressed: submit,
                child: const Text('Lưu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _pumpForm(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const _FormHost());
  await tester.pumpAndSettle();
}

Future<void> _fillRequired(WidgetTester tester) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Họ và tên *'),
      'Nguyễn Văn A');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Email *'), 'a@example.com');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Địa chỉ *'), 'Tokyo');
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Kĩ sư').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'bỏ trống mục đích và thời gian tập vẫn submit được khi đủ field bắt buộc',
      (tester) async {
    await _pumpForm(tester);

    expect(find.text('Mục đích tập luyện *'), findsNothing);
    expect(find.text('Thời gian đã tập luyện *'), findsNothing);
    expect(find.text('Mục đích tập luyện'), findsOneWidget);
    expect(find.text('Thời gian đã tập luyện'), findsOneWidget);
    expect(find.text('Chưa chọn'), findsNWidgets(2));

    await _fillRequired(tester);
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    final host = tester.state<_FormHostState>(find.byType(_FormHost));
    expect(host.submitted, isTrue);
    expect(host.purpose, isNull);
    expect(host.experience, isNull);
    expect(find.text('Vui lòng nhập họ tên'), findsNothing);
    expect(find.text('Vui lòng nhập địa chỉ'), findsNothing);
    expect(find.text('Vui lòng chọn loại visa'), findsNothing);
  });

  testWidgets('họ tên, địa chỉ, visa vẫn bắt buộc', (tester) async {
    await _pumpForm(tester);

    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập họ tên'), findsOneWidget);
    expect(find.text('Vui lòng nhập địa chỉ'), findsOneWidget);
    expect(find.text('Vui lòng chọn loại visa'), findsOneWidget);

    final host = tester.state<_FormHostState>(find.byType(_FormHost));
    expect(host.submitted, isFalse);
  });

  testWidgets('dropdown tập luyện chọn lại được Chưa chọn', (tester) async {
    await _pumpForm(tester);

    await tester.tap(find.byType(DropdownButtonFormField<GuestTrainingPurpose?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rèn luyện sức khỏe').last);
    await tester.pumpAndSettle();

    var host = tester.state<_FormHostState>(find.byType(_FormHost));
    expect(host.purpose, GuestTrainingPurpose.fitness);

    await tester.tap(find.byType(DropdownButtonFormField<GuestTrainingPurpose?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chưa chọn').last);
    await tester.pumpAndSettle();

    host = tester.state<_FormHostState>(find.byType(_FormHost));
    expect(host.purpose, isNull);
  });
}
