import 'package:daftar/data/models.dart';
import 'package:daftar/features/family/family_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

Document _doc(String person, DocType t, DateTime expiry) => Document(
  id: '$person-${t.api}',
  personId: person,
  type: t,
  status: 'confirmed',
  expiryDate: expiry,
  issueDate: null,
  needsConfirming: const [],
);

void main() {
  const people = [
    Person(id: 'p1', name: 'Aisha', relation: 'self'),
    Person(id: 'p2', name: 'Yusuf', relation: 'child'),
    Person(id: 'p3', name: 'Mariam', relation: 'child'),
  ];

  test(
    'family check: missing insurance, insurance ending before the visa (E-016)',
    () {
      final notes = familyInsuranceNotes(people, [
        _doc('p1', DocType.residenceVisa, DateTime(2027, 1, 15)),
        _doc('p1', DocType.healthInsurance, DateTime(2027, 6, 1)),
        _doc('p2', DocType.residenceVisa, DateTime(2027, 3, 1)),
        _doc('p3', DocType.residenceVisa, DateTime(2027, 3, 1)),
        _doc('p3', DocType.healthInsurance, DateTime(2027, 1, 1)),
      ]);
      expect(notes, hasLength(2));
      expect(notes[0], startsWith('Yusuf has no health insurance in Daftar'));
      expect(notes[1], startsWith("Mariam's insurance ends on 1 Jan 2027"));
    },
  );

  testWidgets('each person shows their documents (E-001)', (tester) async {
    final api = FakeApi();
    api.documents.add(_doc('p1', DocType.residenceVisa, DateTime(2027, 2, 14)));
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Family'));
    await tester.pumpAndSettle();
    expect(find.textContaining('4 documents'), findsOneWidget);
    expect(find.byKey(const Key('family-check')), findsOneWidget);
    expect(
      find.textContaining('Your insurance ends on 15 Dec 2026'),
      findsOneWidget,
    );

    await tester.tap(find.text('Aisha Rahman'));
    await tester.pumpAndSettle();
    expect(find.text('Expires 1 May 2030'), findsOneWidget);
  });
}
