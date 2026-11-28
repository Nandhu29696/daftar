import 'package:add_2_calendar/add_2_calendar.dart' as cal;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../app/l10n.dart';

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
        const _HowThisPlanWorks(),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  key: const Key('plan-progress'),
                  value: _actions.isEmpty
                      ? 1
                      : (_actions.length - pending) / _actions.length,
                  minHeight: 8,
                  backgroundColor: Palette.line,
                  color: Palette.green,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${_actions.length - pending}/${_actions.length} ${tr('decided')}',
              style: const TextStyle(fontSize: 13, color: Palette.muted),
            ),
          ],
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

/// The plan in three lines: order from the rules, approve what you want, what approving does.
class _HowThisPlanWorks extends StatelessWidget {
  const _HowThisPlanWorks();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Palette.primarySoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'How this plan works',
          style: TextStyle(
            color: Palette.primary,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        SizedBox(height: 6),
        _HowLine(
          '1',
          'The steps are in the order the official rules require. Do step 1 first.',
        ),
        _HowLine(
          '2',
          'Each step has small actions. Approve the ones you want, edit or reject the rest.',
        ),
        _HowLine(
          '3',
          'Nothing is added to your calendar or sent until you approve it.',
        ),
      ],
    ),
  );
}

class _HowLine extends StatelessWidget {
  const _HowLine(this.n, this.text);
  final String n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$n.',
          style: const TextStyle(
            color: Palette.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Palette.primary,
              fontSize: 14,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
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
              if (first.documentId != null && first.docType != 'other')
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: Key('form-pack-$number'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => context.push(
                      '/form-pack/${first.documentId}',
                      extra: title,
                    ),
                    icon: const Icon(Icons.assignment_outlined, size: 18),
                    label: const Text('Form answers and official link'),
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

  /// What approving this action does, in plain words (E-024).
  static String whatApprovingDoes(PlanAction a) => a.appointment != null
      ? 'If you approve: a calendar entry reminds you to book the appointment.'
      : switch (a.kind) {
          'calendar_event' =>
            'If you approve: this date goes into your calendar.',
          'reminder' => 'If you approve: Daftar reminds you on this date.',
          'checklist' => 'If you approve: you get this checklist to tick off.',
          'draft_message' =>
            'If you approve: you get this message to copy and send yourself.',
          _ => 'If you approve: Daftar adds this to your plan.',
        };

  static const _kindLabel = {
    'calendar_event': 'Calendar entry',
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
      action.appointment != null
          ? 'Appointment to book'
          : _kindLabel[action.kind] ?? action.kind,
      if (date != null) formatDate(date),
      if (action.edited) 'edited by you',
      if (action.autoApproved) 'approved by your setting',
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
            if (action.appointment != null) ...[
              if (action.note != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 32, top: 6),
                  child: Text(
                    action.note!,
                    style: const TextStyle(fontSize: 14, height: 1.4),
                  ),
                ),
              for (final l in action.links)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 20),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(l.url),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: Text(
                        l.verified
                            ? l.label
                            : '${l.label} (page not yet checked)',
                      ),
                    ),
                  ),
                ),
            ],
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
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 32, top: 8),
                child: Text(
                  whatApprovingDoes(action),
                  style: const TextStyle(
                    color: Palette.primary,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 10),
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
                      key: Key('edit-${action.id}'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: busy
                          ? null
                          : () async {
                              final updated =
                                  await showModalBottomSheet<PlanAction>(
                                    context: context,
                                    isScrollControlled: true,
                                    showDragHandle: true,
                                    builder: (_) =>
                                        EditActionSheet(action: action),
                                  );
                              if (updated != null) onUpdated(updated);
                            },
                      child: const Text('Edit'),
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

/// D-041: change a proposed action before approving it. Each kind has its own fields; the
/// server checks them again (dates from today up to the expiry).
class EditActionSheet extends StatefulWidget {
  const EditActionSheet({super.key, required this.action});
  final PlanAction action;

  @override
  State<EditActionSheet> createState() => _EditActionSheetState();
}

class _EditActionSheetState extends State<EditActionSheet> {
  PlanAction get a => widget.action;
  late final _title = TextEditingController(text: a.title);
  late final _subject = TextEditingController(text: a.draftSubject ?? '');
  late final _body = TextEditingController(text: a.draftBody ?? '');
  late final _items = TextEditingController(text: a.items.join('\n'));
  late DateTime? _date = a.date;
  bool _busy = false;
  String? _error;

  bool get _hasDate => a.kind == 'calendar_event' || a.kind == 'reminder';

  @override
  void dispose() {
    for (final c in [_title, _subject, _body, _items]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(Services.of(context).now());
    final due = DateTime.tryParse((a.payload['due_date'] as String?) ?? '');
    final last = due == null || due.isBefore(today)
        ? today.add(const Duration(days: 365))
        : due;
    final initial =
        _date == null || _date!.isBefore(today) || _date!.isAfter(last)
        ? today
        : _date!;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: last,
      helpText: due == null
          ? 'Pick a date'
          : 'Up to the expiry (${formatDate(due)})',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Give it a title.');
      return;
    }
    final items = [
      for (final line in _items.text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    if (a.kind == 'checklist' && items.isEmpty) {
      setState(() => _error = 'Keep at least one item.');
      return;
    }
    if (a.kind == 'draft_message' && _body.text.trim().isEmpty) {
      setState(() => _error = 'The message can\'t be empty.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final nav = Navigator.of(context);
    try {
      final updated = await Services.of(context).api.editAction(
        a.id,
        title: title == a.title ? null : title,
        date: _hasDate && _date != a.date ? _date : null,
        subject: a.kind == 'draft_message' ? _subject.text.trim() : null,
        body: a.kind == 'draft_message' ? _body.text.trim() : null,
        items: a.kind == 'checklist' ? items : null,
      );
      nav.pop(updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Edit before you approve',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('edit-title'),
            controller: _title,
            decoration: InputDecoration(labelText: tr('Title')),
          ),
          if (_hasDate) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('edit-date'),
              icon: const Icon(Icons.event),
              label: Text(_date == null ? 'Pick a date' : formatDate(_date!)),
              onPressed: _pickDate,
            ),
          ],
          if (a.kind == 'checklist') ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('edit-items'),
              controller: _items,
              minLines: 3,
              maxLines: 10,
              decoration: InputDecoration(labelText: tr('Items, one per line')),
            ),
          ],
          if (a.kind == 'draft_message') ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('edit-subject'),
              controller: _subject,
              decoration: InputDecoration(labelText: tr('Subject')),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('edit-body'),
              controller: _body,
              minLines: 4,
              maxLines: 12,
              decoration: InputDecoration(labelText: tr('Message')),
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Palette.red)),
            ),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('edit-save'),
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Saving…' : 'Save changes'),
          ),
          const SizedBox(height: 6),
          const Text(
            'Nothing happens until you approve it.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Palette.muted, fontSize: 13),
          ),
        ],
      ),
    ),
  );
}
