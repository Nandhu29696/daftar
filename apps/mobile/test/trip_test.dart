import 'package:daftar/data/models.dart';
import 'package:daftar/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

Future<void> openTrips(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.byKey(const Key('open-trip')), 200);
  await tester.tap(find.byKey(const Key('open-trip')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'plan a trip: destination, dates, then the verdict first (E-023)',
    (tester) async {
      final api = FakeApi();
      await pumpApp(tester, api: api);
      await openTrips(tester);
      expect(find.text('How trip plans work'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trip-new')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('trip-make')));
      await tester.pump();
      expect(find.text('Choose where you are going.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('trip-search')), 'Lond');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('London'));
      await tester.pumpAndSettle();
      expect(find.text('England, United Kingdom'), findsOneWidget);

      await tester.tap(find.byKey(const Key('trip-make')));
      await tester.pump();
      expect(
        find.text('Choose when you leave and when you are back.'),
        findsOneWidget,
      );

      for (final key in ['trip-depart', 'trip-back']) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byKey(const Key('trip-make')));
      await tester.tap(find.byKey(const Key('trip-make')));
      await tester.pumpAndSettle();

      expect(api.createdTrips, hasLength(1));
      expect(find.text("Don't travel yet"), findsOneWidget);
      expect(
        find.text(
          'Residence visa expires on 15 Jan 2027, before you are back.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Documents that are fine for this trip: 1'),
        findsOneWidget,
      );
      expect(find.text('Waiting for your approval'), findsOneWidget);
      expect(
        find.textContaining('The forecast is available from'),
        findsOneWidget,
      );
    },
  );

  testWidgets('ask for changes, then approve; Home shows the next trip', (
    tester,
  ) async {
    final api = FakeApi();
    api.trips = [];
    await pumpApp(tester, api: api);
    // Start from an existing draft.
    await api.createTrip(
      destination: (await api.places('London')).single,
      depart: DateTime(2026, 12, 20),
      back: DateTime(2027, 1, 20),
    );
    await openTrips(tester);
    await tester.tap(find.byKey(const Key('trip-trip-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('trip-revise')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('trip-feedback')),
      'Fewer activities',
    );
    await tester.tap(find.byKey(const Key('trip-feedback-send')));
    await tester.pumpAndSettle();
    expect(api.tripFeedback, ['Fewer activities']);
    await tester.scrollUntilVisible(find.text('A calmer week in London.'), 200);
    expect(find.text('A calmer week in London.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('trip-approve')));
    await tester.pumpAndSettle();
    expect(api.trips.single.approved, isTrue);
    expect(find.text('Approved'), findsWidgets); // the chip and the button
  });

  testWidgets('Home shows the next trip with its verdict', (tester) async {
    final api = FakeApi()
      ..trips = [TripPlan.fromJson(FakeApi.tripJson(status: 'approved'))];
    await pumpApp(tester, api: api);
    final home = find
        .descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('NEXT TRIP'),
      200,
      scrollable: home,
    );
    expect(find.text('London'), findsOneWidget);
    expect(find.text("Don't travel yet"), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('trip-trip-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('trip-trip-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trip-verdict')), findsOneWidget);
  });
}
