import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maidenhead_wear/models/app_settings.dart';
import 'package:maidenhead_wear/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'settings allows selecting and saving eight-character precision',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen(initialSettings: AppSettings())),
      );

      await tester.tap(find.widgetWithText(ChoiceChip, '8'));
      await tester.pumpAndSettle();
      expect(find.text('Extended · about 800 m wide'), findsOneWidget);
      expect(
        (await SharedPreferences.getInstance()).getInt('locator_precision'),
        8,
      );
    },
  );
}
