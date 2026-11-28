import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context);
    return LoadView<List<Document>>(
      load: services.api.listDocuments,
      builder: (context, docs, reload) => RefreshIndicator(
        onRefresh: reload,
        child: docs.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  Text(
                    'No documents yet.',
                    style: TextStyle(color: Palette.muted),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: docs.length + 1,
                separatorBuilder: (_, i) =>
                    SizedBox(height: i == 0 && !_anyConflict(docs) ? 0 : 10),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _anyConflict(docs)
                        ? const _ConflictBanner()
                        : const SizedBox.shrink();
                  }
                  final d = docs[index - 1];
                  if (d.inConflict) {
                    return _ConflictCard(
                      document: d,
                      onKeep: () => _keep(context, d, reload),
                    );
                  }
                  return Card(
                    child: ListTile(
                      minVerticalPadding: 12,
                      title: Text(
                        d.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        d.hasNoExpiry
                            ? 'No expiry date'
                            : d.expiryDate == null
                            ? 'Expiry date needed'
                            : 'Expires ${formatDate(d.expiryDate!)}',
                      ),
                      trailing: StatusPill.forUrgency(
                        urgencyOf(d, services.now()),
                      ),
                      onTap: d.needsConfirmation
                          ? () => _confirm(context, d, reload)
                          : null,
                    ),
                  );
                },
              ),
      ),
    );
  }

  static bool _anyConflict(List<Document> docs) =>
      docs.any((d) => d.inConflict);

  /// D-053: the user says which copy is right; the other is archived and the plan updated.
  Future<void> _keep(
    BuildContext context,
    Document d,
    Future<void> Function() reload,
  ) async {
    final expiry = d.expiryDate;
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Keep this ${d.type.label}?'),
        content: Text(
          'The one that expires '
          '${expiry == null ? 'on another date' : 'on ${formatDate(expiry)}'} '
          'will be used for your plan. The other copy is archived.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keep this one'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    final api = Services.of(context).api;
    try {
      await api.keepDocument(d.id);
      refreshPlanQuietly(api);
      if (context.mounted) {
        showMessage(context, 'Kept. Your plan is being updated.');
      }
    } on ApiException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
    await reload();
  }

  /// Agent Card step 3: a date read below 80% is confirmed by the user, never guessed (D-042).
  Future<void> _confirm(
    BuildContext context,
    Document d,
    Future<void> Function() reload,
  ) async {
    await context.push(
      '/documents/confirm',
      extra: (document: d, person: null),
    );
    await reload();
  }
}

class _ConflictBanner extends StatelessWidget {
  const _ConflictBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Palette.amberSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.warning_amber_rounded, color: Palette.amber),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Two copies of a document disagree. Keep the right one: neither is '
            'in your plan until you do.',
            style: TextStyle(color: Palette.amber, height: 1.35),
          ),
        ),
      ],
    ),
  );
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard({required this.document, required this.onKeep});

  final Document document;
  final VoidCallback onKeep;

  @override
  Widget build(BuildContext context) {
    final d = document;
    final dates = [
      if (d.issueDate != null) 'Issued ${formatDate(d.issueDate!)}',
      d.expiryDate == null
          ? 'Expiry date needed'
          : 'Expires ${formatDate(d.expiryDate!)}',
    ].join(' · ');
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Palette.amber, width: 1.2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    d.type.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const StatusPill(
                  'Disagrees',
                  fg: Palette.amber,
                  bg: Palette.amberSoft,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(dates, style: const TextStyle(color: Palette.muted)),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                key: Key('keep-${d.id}'),
                onPressed: onKeep,
                child: const Text('Keep this one'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
