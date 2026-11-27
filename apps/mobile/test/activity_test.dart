import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  testWidgets('Activity lists what Daftar and you did, by day (E-011)', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Privacy').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('open-activity')),
      200,
    );
    await tester.tap(find.byKey(const Key('open-activity')));
    await tester.pumpAndSettle();

    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('TODAY'), findsOneWidget); // the app's "now" is 1 Dec 2026
    expect(find.text('YESTERDAY'), findsOneWidget);
    expect(find.text("You approved: Renew Mariam's insurance"), findsOneWidget);
    expect(find.text('You · 09:30'), findsOneWidget);
    expect(
      find.text('Daftar proposed 17 steps for your approval'),
      findsOneWidget,
    );
    expect(find.text('Daftar · 06:00'), findsOneWidget);
    expect(
      find.text('Daftar declined a request outside what it does'),
      findsOneWidget,
    );
  });

  testWidgets('an empty feed says so', (tester) async {
    final api = FakeApi()..activity = [];
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Privacy').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('open-activity')),
      200,
    );
    await tester.tap(find.byKey(const Key('open-activity')));
    await tester.pumpAndSettle();
    expect(find.text('Nothing yet.'), findsOneWidget);
  });
}
