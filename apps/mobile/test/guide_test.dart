import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  testWidgets(
    'first run shows How Daftar works once; ? opens it again (E-024)',
    (tester) async {
      await pumpApp(tester, api: FakeApi(), guideSeen: false);
      expect(find.text('Add your documents'), findsOneWidget);
      await tester.tap(find.byKey(const Key('guide-next')));
      await tester.pumpAndSettle();
      expect(find.text('Get a plan in the right order'), findsOneWidget);
      await tester.tap(find.byKey(const Key('guide-next')));
      await tester.pumpAndSettle();
      expect(find.text('You stay in control'), findsOneWidget);
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('guide-next')), findsNothing);

      await tester.tap(find.byKey(const Key('open-guide')));
      await tester.pumpAndSettle();
      expect(find.text('Add your documents'), findsOneWidget);
      await tester.tap(find.byKey(const Key('guide-skip')));
      await tester.pumpAndSettle();
      expect(find.text('Add your documents'), findsNothing);
    },
  );

  testWidgets('each proposed step says what approving does, with progress', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Review plan'));
    await tester.pumpAndSettle();
    expect(find.text('How this plan works'), findsOneWidget);
    expect(find.byKey(const Key('plan-progress')), findsOneWidget);
    expect(find.text('0/2 decided'), findsOneWidget);
    expect(find.textContaining('If you approve:'), findsWidgets);
  });
}
