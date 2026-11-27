import 'package:add_2_calendar/add_2_calendar.dart' as cal;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// The approval point: nothing runs until the user approves it (Agent Card).
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your renewal plan')),
    body: LoadView<Plan?>(
      load: Services.of(context).api.getPlan,
      builder: (context, plan, reload) => plan == null
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No plan yet. Add your documents and Daftar will build one.',
                style: TextStyle(color: Palette.muted, fontSize: 15),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                await Services.of(context).api.refreshPlan();
                await reload();
              },
              child: _PlanBody(plan: plan),
            ),
    ),
  );
}

class _PlanBody extends StatefulWidget {
  const _PlanBody({required this.plan});
  final Plan plan;

  @override
  State<_PlanBody> createState() => _PlanBodyState();
}

class _PlanBodyState extends State<_PlanBody> {
  late List<PlanAction> _actions = [...widget.plan.actions];
  final Set<String> _busy = {};

  Future<void> _decide(PlanAction a, {required bool approve}) async {
    final api = Services.of(context).api;
    setState(() => _busy.add(a.id));
    try {
      final updated = approve
          ? await api.approve(a.id)
          : await api.reject(a.id);
      setState(
        () => _actions = [for (final x in _actions) x.id == a.id ? updated : x],
      );
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy.remove(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _actions.where((a) => a.isProposed).length;
    // Actions grouped by the plan step they belong to, in step order.
    final steps = <int, List<PlanAction>>{};
    for (final a in _actions) {
      (steps[a.step] ??= []).add(a);
    }
    final ordered = steps.keys.toList()..sort();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        if (widget.plan.summary != null)
          Text(
            widget.plan.summary!,
            style: const TextStyle(fontSize: 17, height: 1.4),
          ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Palette.primarySoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text(
            'Nothing is added to your calendar or sent until you approve it.',
            style: TextStyle(color: Palette.primary, fontSize: 15),
          ),
        ),
        const SizedBox(height: 16),
        for (final n in ordered) ...[
          _StepHeader(number: n, first: steps[n]!.first),
          const SizedBox(height: 8),
          for (final a in steps[n]!) ...[
            _ActionCard(
              action: a,
              busy: _busy.contains(a.id),
              onApprove: () => _decide(a, approve: true),
              onReject: () => _decide(a, approve: false),
              onUpdated: (updated) => setState(
                () => _actions = [
                  for (final x in _actions) x.id == updated.id ? updated : x,
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
        ],
        Text(
          pending == 0
              ? 'All actions decided.'
              : '$pending of ${_actions.length} actions still need your decision.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Palette.muted),
        ),
        const SizedBox(height: 12),
        const Text(
          'Daftar never submits, pays or signs anything. You apply through ICP or GDRFA yourself.',
          style: TextStyle(fontSize: 13, color: Palette.muted),
        ),
      ],
    );
  }
}

/// "1  Renew your residence visa" with why it comes in this order.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.number, required this.first});
  final int number;
  final PlanAction first;

  @override
  Widget build(BuildContext context) {
    final title = first.stepTitle;
    if (title == null) return const SizedBox.shrink(); // older plans: no steps
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: Palette.primary,
          child: Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if ((first.why ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    first.why!,
                    style: const TextStyle(color: Palette.muted, fontSize: 14),
                  ),
                ),
              if (first.officialChannel != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'You apply through ${first.officialChannel}.',
                    style: const TextStyle(color: Palette.muted, fontSize: 13),
                  ),
                ),
              if (first.simulated)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: StatusPill(
                    'Rule not yet confirmed',
                    fg: Palette.amber,
                    bg: Palette.amberSoft,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.action,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onUpdated,
  });

  final PlanAction action;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final ValueChanged<PlanAction> onUpdated;

  static const _kindLabel = {
    'calendar_event': 'Calendar',
    'reminder': 'Reminder',
    'checklist': 'Checklist',
    'draft_message': 'Message draft',
  };
  static const _kindIcon = {
    'calendar_event': Icons.event_outlined,
    'reminder': Icons.notifications_none,
    'checklist': Icons.checklist,
    'draft_message': Icons.mail_outline,
  };

  @override
  Widget build(BuildContext context) {
    final pill = switch (action.status) {
      'approved' => const StatusPill(
        'Approved',
        fg: Palette.green,
        bg: Palette.greenSoft,
      ),
      'rejected' => const StatusPill(
        'Rejected',
        fg: Palette.red,
        bg: Palette.redSoft,
      ),
      'done' => const StatusPill(
        'Done',
        fg: Palette.green,
        bg: Palette.greenSoft,
      ),
      _ => const StatusPill('Proposed', fg: Palette.grey, bg: Palette.greySoft),
    };
    final date = action.date;
    final detail = [
      _kindLabel[action.kind] ?? action.kind,
      if (date != null) formatDate(date),
      if (action.draftTo != null)
        'to ${action.draftTo == 'hr' ? 'HR' : action.draftTo}',
    ].join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _kindIcon[action.kind] ?? Icons.task_alt,
                  color: Palette.primary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        detail,
                        style: const TextStyle(
                          color: Palette.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                pill,
              ],
            ),
            if (action.items.isNotEmpty &&
                !(action.isApproved || action.isDone)) ...[
              const SizedBox(height: 8),
              for (final item in action.items)
                Padding(
                  padding: const EdgeInsets.only(left: 32, top: 2),
                  child: Text('• $item', style: const TextStyle(fontSize: 14)),
                ),
            ],
            if (action.draftBody != null) ...[
              const SizedBox(height: 8),
              Container(
                margin: const EdgeInsets.only(left: 32),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Palette.ground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  [
                    if ((action.draftSubject ?? '').isNotEmpty)
                      'Subject: ${action.draftSubject}\n',
                    action.draftBody!,
                  ].join('\n'),
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 32, top: 4),
                child: Text(
                  'You send it yourself. Daftar never sends messages for you.',
                  style: TextStyle(color: Palette.muted, fontSize: 12),
                ),
              ),
            ],
            if (action.isApproved || action.isDone)
              _DoIt(action: action, onUpdated: onUpdated),
            if (action.isProposed) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: busy ? null : onApprove,
                      child: const Text('Approve'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: Palette.red,
                      ),
                      onPressed: busy ? null : onReject,
                      child: const Text('Reject'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What the Doer (D-036) offers once an action is approved. Daftar never sends or submits:
/// the phone's calendar saves the event, the user sends the draft.
class _DoIt extends StatefulWidget {
  const _DoIt({required this.action, required this.onUpdated});
  final PlanAction action;
  final ValueChanged<PlanAction> onUpdated;

  @override
  State<_DoIt> createState() => _DoItState();
}

class _DoItState extends State<_DoIt> {
  bool _busy = false;

  PlanAction get a => widget.action;

  Future<void> _run(Future<PlanAction> Function() step) async {
    setState(() => _busy = true);
    try {
      widget.onUpdated(await step());
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addToCalendar() async {
    final api = Services.of(context).api;
    final day = a.date!;
    final opened = await cal.Add2Calendar.addEvent2Cal(
      cal.Event(
        title: a.title,
        description: [
          if ((a.why ?? '').isNotEmpty) a.why!,
          if (a.officialChannel != null)
            'You apply through ${a.officialChannel}.',
          'Planned with Daftar.',
        ].join('\n'),
        startDate: day,
        endDate: day.add(const Duration(days: 1)),
        allDay: true,
      ),
    );
    if (!opened) {
      if (mounted) showMessage(context, 'No calendar app found on this phone.');
      return;
    }
    await _run(() => api.markDone(a.id));
  }

  String get _draftText => [
    if ((a.draftSubject ?? '').isNotEmpty) a.draftSubject!,
    a.draftBody ?? '',
  ].join('\n\n');

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    final date = a.date;
    final children = <Widget>[];
    switch (a.kind) {
      case 'calendar_event' when date != null:
        children.add(
          a.isDone
              ? const _DoneNote('Added to your calendar.')
              : kIsWeb
              ? const _DoneNote(
                  'Open the plan on your phone to add this to your calendar.',
                )
              : OutlinedButton.icon(
                  key: Key('calendar-${a.id}'),
                  icon: const Icon(Icons.event_available),
                  label: const Text('Add to calendar'),
                  onPressed: _busy ? null : _addToCalendar,
                ),
        );
      case 'reminder' when date != null:
        children.add(
          _DoneNote(
            a.isDone
                ? 'Reminder sent.'
                : 'Daftar will remind you on ${formatDate(date)} if reminders are on.',
          ),
        );
      case 'checklist':
        final ticked = a.checked;
        for (final (i, item) in a.items.indexed) {
          children.add(
            CheckboxListTile(
              key: Key('tick-${a.id}-$i'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(item, style: const TextStyle(fontSize: 14)),
              value: ticked.contains(i),
              onChanged: _busy || a.isDone
                  ? null
                  : (on) => _run(
                      () => api.saveChecklist(
                        a.id,
                        on == true ? {...ticked, i} : ({...ticked}..remove(i)),
                      ),
                    ),
            ),
          );
        }
        if (a.isDone) children.add(const _DoneNote('All ready.'));
      case 'draft_message':
        children.add(
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copy'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _draftText));
                  if (context.mounted) showMessage(context, 'Copied.');
                },
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.share, size: 18),
                label: const Text('Share'),
                onPressed: () => SharePlus.instance.share(
                  ShareParams(text: a.draftBody, subject: a.draftSubject),
                ),
              ),
              if (!a.isDone)
                TextButton(
                  key: Key('sent-${a.id}'),
                  onPressed: _busy
                      ? null
                      : () => _run(() => api.markDone(a.id)),
                  child: const Text('I sent it'),
                ),
            ],
          ),
        );
        if (a.isDone) children.add(const _DoneNote('Marked as sent.'));
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(left: 32, top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _DoneNote extends StatelessWidget {
  const _DoneNote(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(color: Palette.muted, fontSize: 13));
}
