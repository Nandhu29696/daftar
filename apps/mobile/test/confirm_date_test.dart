import 'package:daftar/data/models.dart';
import 'package:daftar/features/documents/confirm_date_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

void main() {
  group('day-first dates', () {
    test('UAE order, any separator, Arabic-Indic digits', () {
      expect(parseDayFirst('20/01/2027'), DateTime(2027, 1, 20));
      expect(parseDayFirst('20-1-2027'), DateTime(2027, 1, 20));
      expect(parseDayFirst(' 5.12.2026 '), DateTime(2026, 12, 5));
      expect(parseDayFirst('٢٠/٠١/٢٠٢٧'), DateTime(2027, 1, 20));
    });

    test('impossible or ambiguous dates are refused', () {
      expect(parseDayFirst('31/02/2027'), isNull);
      expect(parseDayFirst('20/13/2027'), isNull);
      expect(
        parseDayFirst('2027-01-20'),
        isNull,
      ); // year first is not how cards print
      expect(parseDayFirst('20/01/27'), isNull);
      expect(parseDayFirst('20/01/1899'), isNull);
    });
  });

  testWidgets('an unsure date is checked, corrected and confirmed', (
    tester,
  ) async {
    final api = FakeApi();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Emirates ID'));
    await tester.pumpAndSettle();

    expect(find.text("We're not sure about the expiry date"), findsOneWidget);
    final box = find.descendant(
      of: find.byKey(const Key('expiry')),
      matching: find.byType(TextField),
    );
    expect(
      find.text('= 20 January 2027'),
      findsOneWidget,
    ); // prefilled with the read

    await tester.enterText(box, '31/02/2027');
    await tester.pump();
    expect(find.text('Not a valid date yet'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-date')));
    await tester.pumpAndSettle();
    expect(api.confirmed, isEmpty);

    await tester.enterText(box, '21/01/2027');
    await tester.pump();
    expect(find.text('= 21 January 2027'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('confirm-date')));
    await tester.tap(find.byKey(const Key('confirm-date')));
    await tester.pumpAndSettle();
    expect(api.confirmed.single.id, 'd3');
    expect(api.confirmed.single.expiry, DateTime(2027, 1, 21));
    expect(api.refreshes, 1); // the plan is rebuilt
    expect(find.text('Good morning, Aisha'), findsOneWidget);
  });

  testWidgets('an other card with no expiry is saved without one (D-052)', (
    tester,
  ) async {
    final api = FakeApi();
    api.documents.add(
      const Document(
        id: 'd8',
        personId: 'p1',
        type: DocType.other,
        status: 'needs_confirmation',
        expiryDate: null,
        issueDate: null,
        needsConfirming: ['expiry_date'],
        fields: {'title': 'Community Library Card'},
      ),
    );
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Community Library Card'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Expiry date needed'), findsWidgets);
    await tester.tap(find.text('Community Library Card'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('no-expiry')));
    await tester.tap(find.byKey(const Key('no-expiry')));
    await tester.pumpAndSettle();
    expect(api.confirmed.single.id, 'd8');
    expect(api.confirmed.single.expiry, isNull);
    expect(api.confirmed.single.noExpiry, isTrue);
  });

  test('only a confirmed other card counts as having no expiry', () {
    const card = Document(
      id: 'x',
      personId: 'p1',
      type: DocType.other,
      status: 'confirmed',
      expiryDate: null,
      issueDate: null,
      needsConfirming: [],
      fields: {'title': 'Gym card'},
    );
    expect(card.hasNoExpiry, isTrue);
    expect(card.name, 'Gym card');
  });
}
