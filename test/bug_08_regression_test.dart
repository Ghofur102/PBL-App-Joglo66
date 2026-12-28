import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbl_app_joglo66/screens/auth/login_auth_screen.dart';

void main() {
  testWidgets(
    'BUG-08 Regression: 320px login form with 5-char password displays full error without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: LoginAuthScreen(),
        ),
      );

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));

      await tester.enterText(fields.at(0), 'admin@joglo66.test');
      await tester.enterText(fields.at(1), '12345');

      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Password minimal 6 karakter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
