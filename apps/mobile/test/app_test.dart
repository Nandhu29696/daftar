import 'dart:typed_data';

import 'package:daftar/app/app.dart';
import 'package:daftar/data/api.dart';
import 'package:daftar/data/models.dart';
import 'package:daftar/data/push.dart';
import 'package:daftar/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import 'fakes.dart';

final today = DateTime(2026, 12, 1);

Future<void> pumpApp(
  WidgetTester tester, {
  FakeApi? api,
  FakeAuth? auth,
  FakePush? push,
  FakeLocation? location,
  bool guideSeen = true,
}) async {
  SharedPreferences.setMockInitialValues({'guide_seen_v1': guideSeen});
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    DaftarApp(
      api: api ?? FakeApi(),
      auth: auth ?? FakeAuth(),
      push: push ?? const NoPushService(),
      now: () => today,
      location: location ?? FakeLocation(),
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
      expect(find.byKey(const Key('sign-in')), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Email'),
        'aisha@example.test',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'wrong',
      );
      await tester.tap(find.byKey(const Key('sign-in')));
      await tester.pumpAndSettle();
      expect(find.text("That email and password don't match."), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Password'),
        'right',
      );
      await tester.tap(find.byKey(const Key('sign-in')));
      await tester.pumpAndSettle();
      expect(find.text('Good morning, Aisha'), findsOneWidget);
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
    expect(find.text('Tuesday 1 December'), findsOneWidget);
    // Insurance ends in 14 days, the Emirates ID date was read below 80%, the passport is fine.
    final home = find
        .descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Check date'),
      200,
      scrollable: home,
    );
    expect(find.text('Renew now'), findsOneWidget);
    expect(find.text('Check date'), findsOneWidget);
    expect(find.text('You · expires in 14 days'), findsOneWidget);
    // Fine documents are compact tiles under "All good", as in the design.
    await tester.scrollUntilVisible(
      find.text('Valid to May 2030'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('All good'), findsOneWidget);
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
    expect(find.text('1/2 decided'), findsOneWidget); // progress at the top

    await tester.scrollUntilVisible(find.text('Reject'), 100);
    await tester.ensureVisible(find.text('Reject'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();
    expect(api.rejected, ['a2']);
    await tester.scrollUntilVisible(find.text('All actions decided.'), 200);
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
    expect(find.text('Good morning, Aisha'), findsOneWidget);
    expect(api.refreshes, 1); // the plan is rebuilt in the background (D-035)
  });

  group('reading on the server', () {
    setUp(() => ImagePickerPlatform.instance = _FakeCamera());

    Future<void> takePhotoOnServer(WidgetTester tester, FakeApi api) async {
      await pumpApp(tester, api: api);
      await tester.tap(find.byTooltip('Add a document'));
      await tester.pumpAndSettle();
      await tester.tap(find.text("On Daftar's server"));
      await tester.tap(find.text('Take photo'));
      await tester.pumpAndSettle();
    }

    testWidgets('a confident read is saved and the user goes Home', (
      tester,
    ) async {
      final api = FakeApi();
      await takePhotoOnServer(tester, api);
      expect(api.reads, ['visa.jpg']);
      expect(
        find.text('Saved your Residence visa, valid until 14 Feb 2027.'),
        findsOneWidget,
      );
      expect(find.text('Good morning, Aisha'), findsOneWidget);
    });

    testWidgets('a repeat says so and adds nothing new (D-053)', (
      tester,
    ) async {
      final api = FakeApi()
        ..readResult = ReadResult(
          document: Document(
            id: 'd2',
            personId: 'p1',
            type: DocType.passport,
            status: 'confirmed',
            expiryDate: DateTime(2030, 5, 1),
            issueDate: DateTime(2020, 5, 2),
            needsConfirming: const [],
            match: const DocumentMatch(
              kind: 'duplicate',
              message:
                  'You already saved this document, so nothing new was added.',
            ),
          ),
          suspiciousText: false,
        );
      await takePhotoOnServer(tester, api);
      expect(
        find.text('You already saved this document, so nothing new was added.'),
        findsOneWidget,
      );
      expect(find.text('Good morning, Aisha'), findsOneWidget);
    });

    testWidgets('copies that disagree open Documents to settle them (D-053)', (
      tester,
    ) async {
      const message = 'This disagrees with one you saved before.';
      final api = FakeApi()
        ..readResult = ReadResult(
          document: Document(
            id: 'd9',
            personId: 'p1',
            type: DocType.residenceVisa,
            status: 'conflict',
            expiryDate: DateTime(2027, 7, 15),
            issueDate: DateTime(2025, 1, 16),
            needsConfirming: const [],
            match: const DocumentMatch(kind: 'conflict', message: message),
          ),
          suspiciousText: false,
        );
      await takePhotoOnServer(tester, api);
      expect(find.text(message), findsOneWidget);
      expect(find.text('Documents'), findsWidgets);
    });

    testWidgets('unsure dates send the user to check them', (tester) async {
      final api = FakeApi()
        ..readResult = ReadResult(
          document: Document(
            id: 'd9',
            personId: 'p1',
            type: DocType.tenancyContract,
            status: 'needs_confirmation',
            expiryDate: DateTime(2099, 12, 31),
            issueDate: null,
            needsConfirming: const ['expiry_date'],
          ),
          suspiciousText: true,
        );
      await takePhotoOnServer(tester, api);
      // Straight to the confirm screen (D-042), with the injection warning.
      expect(find.text("We're not sure about the expiry date"), findsOneWidget);
      expect(
        find.text('It had text telling Daftar what to do, which was ignored.'),
        findsOneWidget,
      );
    });

    testWidgets("someone else's card is saved with a warning (D-060)", (
      tester,
    ) async {
      final api = FakeApi()
        ..readResult = ReadResult(
          document: Document(
            id: 'd9',
            personId: 'p1',
            type: DocType.emiratesId,
            status: 'confirmed',
            expiryDate: DateTime(2027, 1, 20),
            issueDate: DateTime(2024, 1, 21),
            needsConfirming: const [],
          ),
          suspiciousText: false,
          ownerMismatch: true,
        );
      await takePhotoOnServer(tester, api);
      expect(
        find.textContaining("The name on it doesn't match this person"),
        findsOneWidget,
      );
    });

    testWidgets('an unreadable photo asks for a retake and stays put', (
      tester,
    ) async {
      final api = FakeApi()
        ..readResult = const ApiException(
          422,
          'retake_needed',
          "The expiry date couldn't be read (glare, bottom right). "
              'Take the photo again in good light.',
        );
      await takePhotoOnServer(tester, api);
      expect(find.textContaining('glare, bottom right'), findsOneWidget);
      expect(find.text('Take photo'), findsOneWidget);
    });
  });

  testWidgets('a session the server refuses offers sign out, not a loop', (
    tester,
  ) async {
    final auth = FakeAuth();
    final api = FakeApi()
      ..failWith = const ApiException(
        401,
        'unauthorized',
        'Sign in to continue.',
      );
    await pumpApp(tester, api: api, auth: auth);
    expect(
      find.textContaining("Daftar's server couldn't confirm your sign-in"),
      findsOneWidget,
    );
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(auth.isSignedIn, isFalse);
  });

  testWidgets('the user keeps the right copy of a document (D-053)', (
    tester,
  ) async {
    final api = FakeApi();
    for (final (id, expiry) in [
      ('v1', DateTime(2027, 1, 15)),
      ('v2', DateTime(2027, 7, 15)),
    ]) {
      api.documents.add(
        Document(
          id: id,
          personId: 'p1',
          type: DocType.residenceVisa,
          status: 'conflict',
          expiryDate: expiry,
          issueDate: DateTime(2025, 1, 16),
          needsConfirming: const [],
        ),
      );
    }
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Documents').last);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Two copies of a document disagree'),
      findsOneWidget,
    );
    expect(find.text('Disagrees'), findsNWidgets(2));

    await tester.scrollUntilVisible(find.byKey(const Key('keep-v1')), 200);
    await tester.tap(find.byKey(const Key('keep-v1')));
    await tester.pumpAndSettle();
    expect(find.text('Keep this Residence visa?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Keep this one'));
    await tester.pumpAndSettle();

    expect(api.kept, ['v1']);
    expect(api.refreshes, 1); // the plan is rebuilt with the kept copy
    expect(find.text('Disagrees'), findsNothing);
    expect(
      find.textContaining('Two copies of a document disagree'),
      findsNothing,
    );
  });
}

/// The camera, in tests: always returns a small JPEG named visa.jpg.
class _FakeCamera extends ImagePickerPlatform {
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile.fromData(
    Uint8List.fromList(const [0xff, 0xd8, 0xff, 0xd9]),
    name: 'visa.jpg',
    path: 'visa.jpg',
    mimeType: 'image/jpeg',
  );
}
