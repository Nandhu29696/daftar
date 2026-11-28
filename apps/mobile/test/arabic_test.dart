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
}
