import 'package:daftar/app/l10n.dart';
import 'package:daftar/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  tearDown(() => appLanguage.value = 'en');

  test('known strings are translated; unknown ones stay as they are', () {
    appLanguage.value = 'ar';
    expect(tr('Sign in'), 'تسجيل الدخول');
    expect(tr('Keep this Emirates ID?'), 'هل تحتفظ بـالهوية الإماراتية؟');
    expect(tr('Something new'), 'Something new');
    appLanguage.value = 'en';
    expect(tr('Sign in'), 'Sign in');
  });

  testWidgets('an Arabic account gets Arabic, right-to-left screens (D-058)', (
    tester,
  ) async {
    final api = FakeApi()
      ..me = const Me(
        id: 'u1',
        language: 'ar',
        consentServerProcessing: true,
        consentFamilyData: true,
      );
    await pumpApp(tester, api: api);
    await tester.pumpAndSettle();

    expect(find.text('راجع الخطة'), findsOneWidget); // Review plan
    expect(find.text('خطتك · 2 بانتظار موافقتك'), findsOneWidget);
    expect(find.text('صباح الخير، Aisha'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('راجع الخطة')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('switching to Arabic in Privacy redraws the open tabs (D-058)', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Privacy'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    // Text that was already on screen, not only text drawn after the switch.
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('الخصوصية والبيانات'), findsWidgets);
    expect(find.text('الرئيسية'), findsOneWidget); // the Home tab label
    expect(find.text('Language'), findsNothing);
  });

  testWidgets(
    'Arabic Home: next trip label translated, temperatures read left to right',
    (tester) async {
      final api = FakeApi()
        ..me = const Me(
          id: 'u1',
          language: 'ar',
          consentServerProcessing: true,
          consentFamilyData: true,
        )
        ..trips = [TripPlan.fromJson(FakeApi.tripJson(status: 'approved'))];
      await pumpApp(tester, api: api);
      await tester.pumpAndSettle();
      expect(find.textContaining('\u206622°–\u206030°\u2069'), findsOneWidget);
      final home = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('الرحلة القادمة'),
        200,
        scrollable: home,
      );
      expect(find.text('NEXT TRIP'), findsNothing);
    },
  );
}
