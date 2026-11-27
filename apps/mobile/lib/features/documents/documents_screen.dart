import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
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
