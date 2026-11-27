import 'package:flutter/material.dart';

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
      builder: (context, plan, _) => plan == null
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No plan yet. Add your documents and Daftar will build one.',
                style: TextStyle(color: Palette.muted, fontSize: 15),
              ),
            )
          : _PlanBody(plan: plan),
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
            color: Palette.tealSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text(
            'Nothing is added to your calendar or sent until you approve it.',
            style: TextStyle(color: Color(0xFF0B3F39), fontSize: 15),
          ),
        ),
        const SizedBox(height: 16),
        for (final a in _actions) ...[
          _ActionCard(
            action: a,
            busy: _busy.contains(a.id),
            onApprove: () => _decide(a, approve: true),
            onReject: () => _decide(a, approve: false),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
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

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.action,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final PlanAction action;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    '${action.stepOrder}. ${action.title}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                pill,
              ],
            ),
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
