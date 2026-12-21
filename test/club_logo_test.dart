import 'package:clb_app/shared/widgets/club_logo.dart';
import 'package:clb_app/shared/widgets/dojo_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ClubLogo trên non-web hiện DojoMark', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ClubLogo(patchSize: 56, beltWidth: 96),
        ),
      ),
    );

    expect(find.byType(DojoMark), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
