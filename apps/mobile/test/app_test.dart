import 'package:daftar/app/app.dart';
import 'package:daftar/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

final today = DateTime(2026, 12, 1);

Future<void> pumpApp(
  WidgetTester tester, {
  FakeApi? api,
  FakeAuth? auth,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    DaftarApp(
      api: api ?? FakeApi(),
      auth: auth ?? FakeAuth(),
      now: () => today,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'signed-out users see sign-in, and land on Home after signing in',
    (tester) async {
      final auth = FakeAuth(signedIn: false);
      await pumpApp(tester, auth: auth);
      expect(find.text('Sign in'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'aisha@example.test',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'wrong',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text("That email and password don't match."), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'right',
      );
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Hello, Aisha'), findsOneWidget);
    },
  );

  testWidgets('Home shows the plan and how urgent each document is', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('YOUR PLAN · 2 ACTIONS TO APPROVE'), findsOneWidget);
    expect(
      find.text('Renew your visa first, then your Emirates ID.'),
      findsOneWidget,
    );
    // Insurance ends in 14 days, the Emirates ID date was read below 80%, the passport is fine.
    expect(find.text('Renew now'), findsOneWidget);
    expect(find.text('Check date'), findsOneWidget);
    expect(find.widgetWithText(StatusPill, 'All good'), findsOneWidget);
  });

  testWidgets('approving an action calls the API and updates the plan', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Review plan'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Nothing is added to your calendar or sent until you approve it.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Approve').first);
    await tester.pumpAndSettle();
    expect(api.approved, ['a1']);
    expect(find.text('Approved'), findsOneWidget);
    expect(
      find.text('1 of 2 actions still need your decision.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();
    expect(api.rejected, ['a2']);
    expect(find.text('All actions decided.'), findsOneWidget);
  });

  testWidgets('privacy switches save consent', (tester) async {
    final api = FakeApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Read documents on our server'));
    await tester.pumpAndSettle();
    expect(api.updates.last['server'], isTrue);
    expect(api.me.consentServerProcessing, isTrue);
  });

  testWidgets('adding a family member without consent explains why', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a family member'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Name'),
      'Yusuf Rahman',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(
      find.text('Adding family members needs your permission first.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(SnackBarAction, 'Privacy'), findsOneWidget);
  });

  testWidgets('a document can be typed in when it cannot be read yet', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.byTooltip('Add a document'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Type the details instead'));
    await tester.pumpAndSettle();
    expect(find.text('Document details'), findsOneWidget);

    await tester.tap(find.text("Save (I'll add the expiry later)"));
    await tester.pumpAndSettle();
    expect(api.saved.single.personId, 'p1');
    expect(
      api.saved.single.expiryDate,
      isNull,
    ); // never guessed: saved as needing a date
    expect(find.text('Hello, Aisha'), findsOneWidget);
  });
}
