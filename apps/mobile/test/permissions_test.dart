import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  testWidgets('private steps can go ahead; messages always ask (E-020)', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('open-permissions')),
      200,
    );
    await tester.tap(find.byKey(const Key('open-permissions')));
    await tester.pumpAndSettle();

    expect(find.text('Messages to anyone else'), findsOneWidget);
    expect(find.byKey(const Key('auto-draft_message')), findsNothing);
    await tester.tap(find.byKey(const Key('auto-reminder')));
    await tester.pumpAndSettle();
    expect(api.updates.last['auto'], {'reminder'});
    expect(api.me.autoApprove, {'reminder'});
  });
}
