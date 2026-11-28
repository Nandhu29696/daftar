import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  testWidgets(
    'trip check: choose dates, see what stops the trip first (E-014)',
    (tester) async {
      final api = FakeApi();
      await pumpApp(tester, api: api);
      await tester.scrollUntilVisible(find.byKey(const Key('open-trip')), 200);
      await tester.tap(find.byKey(const Key('open-trip')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('trip-check')));
      await tester.pump();
      expect(
        find.text('Choose when you leave and when you are back.'),
        findsOneWidget,
      );
      expect(api.trips, isEmpty);

      for (final key in ['trip-depart', 'trip-back']) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const Key('trip-check')));
      await tester.pumpAndSettle();
      expect(api.trips, hasLength(1));
      expect(
        find.text(
          'Residence visa expires on 15 Jan 2027, before you are back.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.block), findsOneWidget);
    },
  );
}
