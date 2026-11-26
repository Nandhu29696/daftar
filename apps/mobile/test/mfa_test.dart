import 'package:daftar/app/router.dart';
import 'package:daftar/features/privacy/privacy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

Finder field(String label) => find.widgetWithText(TextField, label);

Future<void> openMfaSettings(WidgetTester tester) async {
  await tester.tap(find.text('Privacy'));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(PrivacyScreen))).push('/account/mfa');
  await tester.pumpAndSettle();
}

void main() {
  group('redirects', () {
    test('a password sign-in waits on /mfa until the code is in', () {
      final auth = FakeAuth()..authenticatorOn = true;
      expect(authRedirect(auth, '/'), '/mfa');
      expect(authRedirect(auth, '/account/password'), '/mfa');
      expect(authRedirect(auth, '/mfa'), isNull);
      auth.mfaVerified = true;
      expect(authRedirect(auth, '/mfa'), '/');
      expect(authRedirect(auth, '/'), isNull);
    });

    test('a reset link with an authenticator asks for the code first', () {
      final auth = FakeAuth(signedIn: false)
        ..authenticatorOn = true
        ..openResetLink();
      expect(authRedirect(auth, '/reset-password'), '/mfa');
      auth.mfaVerified = true;
      expect(authRedirect(auth, '/'), '/reset-password');
    });

    test('signed out, /mfa goes to sign-in', () {
      expect(authRedirect(FakeAuth(signedIn: false), '/mfa'), '/login');
    });
  });

  testWidgets('sign-in asks for the code, then goes Home', (tester) async {
    final auth = FakeAuth(signedIn: false)..authenticatorOn = true;
    await pumpApp(tester, auth: auth);
    await tester.enterText(field('Email'), 'aisha@example.test');
    await tester.enterText(field('Password'), 'right');
    await tester.tap(find.byKey(const Key('sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your code'), findsOneWidget);

    await tester.enterText(field('6-digit code'), '000000');
    await tester.pumpAndSettle();
    expect(find.text("That code didn't work."), findsOneWidget);

    await tester.enterText(field('6-digit code'), '123456');
    await tester.pumpAndSettle();
    expect(find.text('Good morning, Aisha'), findsOneWidget);
  });

  testWidgets('Privacy links to two-step sign-in', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Two-step sign-in'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(PrivacyScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Two-step sign-in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two-step sign-in'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mfa-start')), findsOneWidget);
  });

  testWidgets('set up with a code, then turn off', (tester) async {
    final auth = FakeAuth();
    await pumpApp(tester, auth: auth);
    await openMfaSettings(tester);

    await tester.tap(find.byKey(const Key('mfa-start')));
    await tester.pumpAndSettle();
    expect(find.text('Copy the key to type it in'), findsOneWidget);

    await tester.enterText(field('6-digit code'), '000000');
    await tester.pumpAndSettle();
    expect(find.text("That code didn't work."), findsOneWidget);
    expect(auth.authenticatorOn, isFalse);

    await tester.enterText(field('6-digit code'), '123456');
    await tester.pumpAndSettle();
    expect(auth.authenticatorOn, isTrue);
    expect(find.text('Two-step sign-in is on'), findsOneWidget);

    await tester.tap(find.byKey(const Key('mfa-remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turn off').last);
    await tester.pumpAndSettle();
    expect(auth.authenticatorOn, isFalse);
    expect(find.byKey(const Key('mfa-start')), findsOneWidget);
  });

  testWidgets('leaving a half-done set-up discards it', (tester) async {
    final auth = FakeAuth();
    await pumpApp(tester, auth: auth);
    await openMfaSettings(tester);
    await tester.tap(find.byKey(const Key('mfa-start')));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(auth.cancelledFactors, ['f1']);
    expect(auth.authenticatorOn, isFalse);
  });
}
