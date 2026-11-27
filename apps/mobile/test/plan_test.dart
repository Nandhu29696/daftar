import 'package:daftar/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

const _visa = {
  'step': 1,
  'step_title': 'Renew your residence visa',
  'why': 'First, because your Emirates ID is renewed with it.',
  'doc_type': 'residence_visa',
  'official_channel': 'ICP or GDRFA',
  'simulated': false,
};

/// A plan as the Planner (D-035) writes it: steps, dates, checklist and a draft.
Plan plannerPlan() => const Plan(
  id: 'plan2',
  summary: 'Renew your visa first, then your Emirates ID.',
  actions: [
    PlanAction(
      id: 'c1',
      stepOrder: 1,
      kind: 'calendar_event',
      title: 'Start residence visa renewal',
      status: 'proposed',
      payload: {..._visa, 'date': '2026-12-16'},
    ),
    PlanAction(
      id: 'c2',
      stepOrder: 2,
      kind: 'checklist',
      title: 'Have ready for the residence visa',
      status: 'proposed',
      payload: {
        ..._visa,
        'items': ['Passport', 'Photo with a white background'],
      },
    ),
    PlanAction(
      id: 'c3',
      stepOrder: 3,
      kind: 'draft_message',
      title: 'Message to HR',
      status: 'proposed',
      payload: {
        ..._visa,
        'to': 'hr',
        'subject': 'Residence visa renewal',
        'body': 'Hello, my residence visa expires on 15 January 2027.',
      },
    ),
    PlanAction(
      id: 'c4',
      stepOrder: 4,
      kind: 'calendar_event',
      title: 'Start Emirates ID renewal',
      status: 'proposed',
      payload: {
        'step': 2,
        'step_title': 'Emirates ID, with the visa',
        'why': 'After the residence visa.',
        'doc_type': 'emirates_id',
        'simulated': true,
        'date': '2026-12-21',
      },
    ),
  ],
);

void main() {
  testWidgets('plan steps show why, when, what to have ready and the draft', (
    tester,
  ) async {
    final api = FakeApi()..plan = plannerPlan();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Review plan'));
    await tester.pumpAndSettle();

    expect(find.text('Renew your residence visa'), findsOneWidget);
    expect(
      find.text('First, because your Emirates ID is renewed with it.'),
      findsOneWidget,
    );
    expect(find.text('You apply through ICP or GDRFA.'), findsOneWidget);
    expect(find.text('Calendar · 16 Dec 2026'), findsOneWidget);
    expect(find.text('• Photo with a white background'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Message draft · to HR'), 200);
    expect(find.text('Message draft · to HR'), findsOneWidget);
    expect(
      find.textContaining('my residence visa expires on 15 January 2027'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(find.text('Rule not yet confirmed'), 200);
    expect(find.text('Emirates ID, with the visa'), findsOneWidget);
  });

  test('older plans without a payload still group by their own order', () {
    const a = PlanAction(
      id: 'x',
      stepOrder: 3,
      kind: 'reminder',
      title: 'Old',
      status: 'proposed',
    );
    expect(a.step, 3);
    expect(a.stepTitle, isNull);
    expect(a.date, isNull);
  });
}
