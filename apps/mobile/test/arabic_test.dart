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
    // Trip check findings come from the API in English (29 Nov phone check).
    expect(
      tr(
        'Health insurance expired on 18 Nov 2026. Renew it before you travel.',
      ),
      'انتهت صلاحية التأمين الصحي في 18 نوفمبر 2026. جدّده قبل السفر.',
    );
    expect(
      tr('Emirates ID expires on 12 Dec 2026, while you are away.'),
      'تنتهي صلاحية الهوية الإماراتية في 12 ديسمبر 2026، أثناء غيابك.',
    );
    expect(
      tr('No residence visa in Daftar: add it to check it.'),
      'لا توجد تأشيرة إقامة في دفتر: أضفها للتحقق منها.',
    );
    expect(
      tr(
        'Residence visa expires on 15 Jan 2027, before you are back (20 Jan 2027). '
        'Renew it before you travel, or you may not be able to return as a resident.',
      ),
      startsWith(
        'تنتهي صلاحية تأشيرة الإقامة في 15 يناير 2027، قبل عودتك (20 يناير 2027)',
      ),
    );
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
