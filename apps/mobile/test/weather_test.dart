import 'package:daftar/data/location.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  testWidgets(
    'Home shows Dubai weather until the user shares their location (E-022)',
    (tester) async {
      final api = FakeApi();
      final location = FakeLocation();
      await pumpApp(tester, api: api, location: location);

      expect(find.byKey(const Key('weather-temp')), findsOneWidget);
      expect(find.text('27°'), findsOneWidget);
      expect(find.text('Clear sky'), findsOneWidget);
      expect(find.text('Dubai'), findsOneWidget);
      expect(find.text('A good day for errands.'), findsOneWidget);
      expect(
        api.weatherCalls.single.lat,
        isNull,
      ); // no position sent without permission

      await tester.tap(find.byKey(const Key('weather-use-location')));
      await tester.pumpAndSettle();
      expect(location.asked, 1);
      expect(api.weatherCalls.last.lat, 25.2);
      expect(find.byKey(const Key('weather-use-location')), findsNothing);
    },
  );

  testWidgets(
    'a refused location is not asked again; the card opens the 7 days',
    (tester) async {
      final api = FakeApi();
      await pumpApp(
        tester,
        api: api,
        location: FakeLocation(state: LocationAccess.denied),
      );
      expect(find.byKey(const Key('weather-use-location')), findsNothing);

      await tester.tap(find.byKey(const Key('weather-card')));
      await tester.pumpAndSettle();
      expect(find.text('Next 7 days'), findsOneWidget);
      expect(find.text('Rain showers'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Weather data by Open-Meteo.com'), findsOneWidget);
    },
  );

  testWidgets('weather down never blocks Home', (tester) async {
    final api = FakeApi()..weatherDown = true;
    await pumpApp(tester, api: api);
    expect(find.text("Weather isn't available right now."), findsOneWidget);
    expect(find.byKey(const Key('open-ask')), findsOneWidget);
  });
}
