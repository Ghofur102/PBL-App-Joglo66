import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbl_app_joglo66/components/app_input_field.dart';
import 'package:pbl_app_joglo66/screens/auth/login_auth_screen.dart';

void main() {
  test('BUG-08: lib/services/Untitled-1.ipynb does not exist', () {
    expect(File('lib/services/Untitled-1.ipynb').existsSync(), isFalse);
  });

  testWidgets(
    'BUG-08: LoginAuthScreen password validation error allows wrapping (errorMaxLines >= 2) on narrow width',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(home: LoginAuthScreen()),
      );

      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Password minimal 6 karakter'), findsOneWidget);

      final appInputFinder = find.byWidgetPredicate(
        (w) => w is AppInputField && w.label == 'Password',
      );
      final appInput = tester.widget<AppInputField>(appInputFinder);
      expect(appInput.errorMaxLines, greaterThanOrEqualTo(2));
    },
  );
}
