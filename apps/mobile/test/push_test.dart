import 'package:daftar/features/privacy/privacy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

Future<void> openPrivacy(WidgetTester tester) async {
  await tester.tap(find.text('Privacy'));
  await tester.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find
        .descendant(
          of: find.byType(PrivacyScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('no reminders switch where push is unavailable', (tester) async {
    await pumpApp(tester);
    await openPrivacy(tester);
    expect(find.byKey(const Key('reminders')), findsNothing);
  });

  testWidgets('turning reminders on registers this phone; test reminder', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api, push: FakePush(api));
    await openPrivacy(tester);
    final toggle = find.byKey(const Key('reminders'));
    await scrollTo(tester, toggle);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(api.devices, {'phone-1'});

    await tester.tap(find.text('Send a test reminder'));
    await tester.pumpAndSettle();
    expect(api.testReminders, 1);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(api.devices, isEmpty);
  });

  testWidgets('blocked notifications explain where to allow them', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api, push: FakePush(api, allow: false));
    await openPrivacy(tester);
    final toggle = find.byKey(const Key('reminders'));
    await scrollTo(tester, toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(api.devices, isEmpty);
    expect(
      find.textContaining('Allow them in your phone settings'),
      findsOneWidget,
    );
  });

  testWidgets('signing out stops reminders to this phone', (tester) async {
    final api = FakeApi()..devices.add('phone-1');
    final auth = FakeAuth();
    await pumpApp(tester, api: api, auth: auth, push: FakePush(api));
    await openPrivacy(tester);
    await scrollTo(tester, find.text('Sign out'));
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(api.devices, isEmpty);
    expect(auth.isSignedIn, isFalse);
  });

  testWidgets('a reminder that arrives while open shows in the app', (
    tester,
  ) async {
    final api = FakeApi();
    final push = FakePush(api);
    await pumpApp(tester, api: api, push: push);
    push.open.add('Your visa renewal opens in 15 days.');
    await tester.pumpAndSettle();
    expect(find.text('Your visa renewal opens in 15 days.'), findsOneWidget);
  });
}
