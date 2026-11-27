import 'package:flutter/material.dart';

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
                itemCount: docs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final d = docs[i];
                  return Card(
                    child: ListTile(
                      minVerticalPadding: 12,
                      title: Text(
                        d.type.label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        d.expiryDate == null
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

  /// Agent Card step 3: a date read below 80% is confirmed by the user, never guessed.
  Future<void> _confirm(
    BuildContext context,
    Document d,
    Future<void> Function() reload,
  ) async {
    final services = Services.of(context);
    final picked = await showDatePicker(
      context: context,
      helpText: 'Expiry date as printed on the ${d.type.label}',
      initialDate: d.expiryDate ?? services.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !context.mounted) return;
    try {
      await services.api.confirmDocument(d.id, expiryDate: picked);
      refreshPlanQuietly(services.api);
      await reload();
    } on ApiException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
  }
}
