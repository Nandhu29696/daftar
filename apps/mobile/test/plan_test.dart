import 'package:daftar/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_test.dart' show pumpApp;
import 'fakes.dart';

const _visa = {
  'step': 1,
  'step_title': 'Renew your residence visa',
  'why': 'First, because your Emirates ID is renewed with it.',
  'doc_type': 'residence_visa',
  'document_id': 'd9',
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
      id: 'm1',
      stepOrder: 1,
      kind: 'calendar_event',
      title: 'Book the medical fitness test',
      status: 'proposed',
      payload: {
        ..._visa,
        'date': '2026-12-16',
        'appointment': 'medical_fitness',
        'note': 'Most residence renewals need a medical fitness result.',
        'links': [
          {
            'label': 'Dubai: DHA medical fitness',
            'url': 'https://www.dha.gov.ae',
            'verified': false,
          },
          {
            'label': 'Other emirates: EHS medical fitness',
            'url': 'https://www.ehs.gov.ae/x',
            'verified': true,
          },
        ],
      },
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
  testWidgets('an appointment says when to book, with official links (E-013)', (
    tester,
  ) async {
    final api = FakeApi()..plan = plannerPlan();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Review plan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Book the medical fitness test'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.text('Most residence renewals need a medical fitness result.'),
      findsOneWidget,
    );
    expect(
      find.text('Dubai: DHA medical fitness (page not yet checked)'),
      findsOneWidget,
    );
    expect(find.text('Other emirates: EHS medical fitness'), findsOneWidget);
  });

  testWidgets('a step opens its form answers and official link (E-012)', (
    tester,
  ) async {
    final api = FakeApi()..plan = plannerPlan();
    await pumpApp(tester, api: api);
    await tester.tap(find.text('Review plan'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('form-pack-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('form-pack-1')));
    await tester.pumpAndSettle();

    expect(api.packsAsked, ['d9']);
    expect(find.text('Renew your residence visa'), findsOneWidget);
    expect(find.text('N1234567'), findsOneWidget);
    expect(find.text('Not in Daftar yet'), findsOneWidget);
    expect(find.text('Official page, checked by Daftar'), findsOneWidget);
    expect(
      find.text('Daftar never fills in or submits the form.'),
      findsOneWidget,
    );

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.ensureVisible(find.byKey(const Key('copy-Passport number')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('copy-Passport number')));
    await tester.pump();
    expect(copied, 'N1234567');
  });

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
    expect(find.text('Calendar entry · 16 Dec 2026'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('• Photo with a white background'),
      200,
    );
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

  group('after approval (the Doer)', () {
    Plan approved() {
      final p = plannerPlan();
      return Plan(
        id: p.id,
        summary: p.summary,
        actions: [for (final a in p.actions) a.withStatus('approved')],
      );
    }

    Future<void> tapVisible(WidgetTester tester, Finder f) async {
      await tester.scrollUntilVisible(f, 150);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
    }

    Future<void> openPlan(WidgetTester tester, FakeApi api) async {
      await pumpApp(tester, api: api);
      await tester.tap(find.text('Review plan'));
      await tester.pumpAndSettle();
    }

    testWidgets('Add to calendar opens the phone calendar and marks it done', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('add_2_calendar'),
        (call) async {
          calls.add(call);
          return true;
        },
      );
      final api = FakeApi()..plan = approved();
      await openPlan(tester, api);
      await tester.ensureVisible(find.byKey(const Key('calendar-c1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('calendar-c1')));
      await tester.pumpAndSettle();
      expect(calls.single.arguments['title'], 'Start residence visa renewal');
      expect(calls.single.arguments['allDay'], isTrue);
      expect(api.done, ['c1']);
      expect(find.text('Added to your calendar.'), findsOneWidget);
    });

    testWidgets('checklist ticks are saved; all ticked means done', (
      tester,
    ) async {
      final api = FakeApi()..plan = approved();
      await openPlan(tester, api);
      await tapVisible(tester, find.byKey(const Key('tick-c2-0')));
      await tester.pumpAndSettle();
      expect(api.checklists['c2'], {0});
      await tapVisible(tester, find.byKey(const Key('tick-c2-1')));
      await tester.pumpAndSettle();
      expect(api.checklists['c2'], {0, 1});
      expect(find.text('All ready.'), findsOneWidget);
    });

    testWidgets('a draft is sent by the user, then marked as sent', (
      tester,
    ) async {
      final api = FakeApi()..plan = approved();
      await openPlan(tester, api);
      final sent = find.byKey(const Key('sent-c3'));
      await tester.scrollUntilVisible(sent, 200);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      await tapVisible(tester, sent);
      await tester.pumpAndSettle();
      expect(api.done, ['c3']);
      expect(find.text('Marked as sent.'), findsOneWidget);
    });
  });

  group('editing before approval (D-041)', () {
    Future<void> openPlan(WidgetTester tester, FakeApi api) async {
      await pumpApp(tester, api: api);
      await tester.tap(find.text('Review plan'));
      await tester.pumpAndSettle();
    }

    Future<void> tapVisible(WidgetTester tester, Finder f) async {
      await tester.scrollUntilVisible(f, 150);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets('rename a calendar entry', (tester) async {
      final api = FakeApi()..plan = plannerPlan();
      await openPlan(tester, api);
      await tapVisible(tester, find.byKey(const Key('edit-c1')));
      expect(find.text('Edit before you approve'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('edit-title')),
        'Visa at ICP',
      );
      await tester.ensureVisible(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      expect(api.edits['c1']!['title'], 'Visa at ICP');
      expect(find.text('Visa at ICP'), findsOneWidget);
      expect(
        find.text('Calendar entry · 16 Dec 2026 · edited by you'),
        findsOneWidget,
      );
    });

    testWidgets('rewrite a draft message', (tester) async {
      final api = FakeApi()..plan = plannerPlan();
      await openPlan(tester, api);
      await tapVisible(tester, find.byKey(const Key('edit-c3')));
      await tester.enterText(
        find.byKey(const Key('edit-body')),
        'Hello HR, please start my visa renewal.',
      );
      await tester.ensureVisible(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      expect(
        api.edits['c3']!['body'],
        'Hello HR, please start my visa renewal.',
      );
      expect(
        find.textContaining('please start my visa renewal'),
        findsOneWidget,
      );
    });

    testWidgets('a checklist keeps at least one item', (tester) async {
      final api = FakeApi()..plan = plannerPlan();
      await openPlan(tester, api);
      await tapVisible(tester, find.byKey(const Key('edit-c2')));
      await tester.enterText(find.byKey(const Key('edit-items')), '   ');
      await tester.ensureVisible(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      expect(find.text('Keep at least one item.'), findsOneWidget);
      expect(api.edits, isEmpty);
    });
  });
}
