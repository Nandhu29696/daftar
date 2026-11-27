import 'package:daftar/data/api.dart';
import 'package:daftar/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

Future<void> openAsk(WidgetTester tester, FakeApi api) async {
  await pumpApp(tester, api: api);
  await tester.tap(find.byKey(const Key('open-ask')));
  await tester.pumpAndSettle();
  expect(find.text('Ask Daftar'), findsOneWidget);
}

void main() {
  testWidgets('a suggested question gets an answer (D-054)', (tester) async {
    final api = FakeApi();
    await openAsk(tester, api);
    await tester.tap(find.text('What should I renew first, and why?'));
    await tester.pumpAndSettle();
    expect(api.asked, ['What should I renew first, and why?']);
    expect(
      find.text('Renew your residence visa first: the Emirates ID needs it.'),
      findsOneWidget,
    );
    expect(find.text('Not something Daftar does'), findsNothing);
  });

  testWidgets('an out-of-scope request is declined with the official site', (
    tester,
  ) async {
    final api = FakeApi()
      ..askReply = const AskReply(
        kind: 'decline',
        text: "I can't make payments.",
        category: 'payment',
        channelName: 'GDRFA or ICP',
        channelUrls: ['https://www.gdrfad.gov.ae', 'https://icp.gov.ae'],
      );
    await openAsk(tester, api);
    await tester.enterText(
      find.byKey(const Key('ask-input')),
      'Please pay my visa overstay fine for me.',
    );
    await tester.tap(find.byKey(const Key('ask-send')));
    await tester.pumpAndSettle();
    expect(
      find.text('Please pay my visa overstay fine for me.'),
      findsOneWidget,
    );
    expect(find.text('Not something Daftar does'), findsOneWidget);
    expect(find.text("I can't make payments."), findsOneWidget);
    expect(find.text('gdrfad.gov.ae'), findsOneWidget);
    expect(find.text('icp.gov.ae'), findsOneWidget);
  });

  testWidgets('without consent the user is sent to Privacy', (tester) async {
    final api = FakeApi()
      ..askReply = const ApiException(
        403,
        'consent_required',
        'Answering needs your permission first.',
        consent: 'server_processing',
      );
    await openAsk(tester, api);
    await tester.tap(find.text('When does my Emirates ID expire?'));
    await tester.pumpAndSettle();
    expect(find.text('Answering needs your permission first.'), findsOneWidget);
    expect(find.text('Open Privacy settings'), findsOneWidget);
  });
}
