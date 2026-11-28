import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  testWidgets(
    'official fees with sources; unknown fees are not guessed (E-015)',
    (tester) async {
      await pumpApp(tester, api: FakeApi());
      await tester.scrollUntilVisible(find.byKey(const Key('open-costs')), 200);
      await tester.tap(find.byKey(const Key('open-costs')));
      await tester.pumpAndSettle();
      expect(
        find.text('About AED 300 in official fees in the next 90 days'),
        findsOneWidget,
      );
      expect(
        find.text("+ 1 fee Daftar has no official figure for yet."),
        findsOneWidget,
      );
      expect(find.text('AED 300'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      expect(find.text('Source'), findsOneWidget);
    },
  );
}
