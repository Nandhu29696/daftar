import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../app/l10n.dart';

const _relations = {
  'spouse': 'Spouse',
  'child': 'Child',
  'parent': 'Parent',
  'domestic_worker': 'Domestic worker',
  'other': 'Other',
};

/// E-016: what each person's insurance means for their visa. Checked from their own
/// documents: ICP needs valid health insurance for every residence renewal.
List<String> familyInsuranceNotes(List<Person> people, List<Document> docs) {
  DateTime? latest(String personId, DocType t) {
    DateTime? best;
    for (final d in docs) {
      if (d.personId == personId && d.type == t && d.expiryDate != null) {
        if (best == null || d.expiryDate!.isAfter(best)) best = d.expiryDate;
      }
    }
    return best;
  }

  final notes = <String>[];
  for (final p in people) {
    final visa = latest(p.id, DocType.residenceVisa);
    final insurance = latest(p.id, DocType.healthInsurance);
    final who = p.isSelf ? 'You have' : '${p.name} has';
    if (visa != null && insurance == null) {
      notes.add(
        '$who no health insurance in Daftar. Every residence renewal needs valid insurance.',
      );
    } else if (visa != null && insurance != null && insurance.isBefore(visa)) {
      final whose = p.isSelf ? 'Your' : "${p.name}'s";
      notes.add(
        '$whose insurance ends on ${formatDate(insurance)}, before the visa '
        '(${formatDate(visa)}). Renew it first: the visa renewal needs it.',
      );
    }
  }
  return notes;
}

/// E-001: everyone you sponsor, each with their documents and what comes next.
class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context);
    return LoadView<(List<Person>, List<Document>)>(
      load: () async {
        final people = services.api.listPeople();
        final docs = services.api.listDocuments();
        return (await people, await docs);
      },
      builder: (context, data, reload) {
        final (people, docs) = data;
        final today = services.now();
        final notes = familyInsuranceNotes(people, docs);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (notes.isNotEmpty) ...[
              Card(
                key: const Key('family-check'),
                color: Palette.amberSoft,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Family check',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      for (final n in notes)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(n, style: const TextStyle(height: 1.35)),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            for (final p in people) ...[
              _PersonCard(
                person: p,
                docs: [
                  for (final d in docs)
                    if (d.personId == p.id) d,
                ]..sort(_byExpiry),
                today: today,
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: () => _add(context, reload),
              icon: const Icon(Icons.add),
              label: const Text('Add a family member'),
            ),
          ],
        );
      },
    );
  }

  static int _byExpiry(Document a, Document b) {
    final x = a.expiryDate, y = b.expiryDate;
    if (x == null) return y == null ? 0 : -1;
    if (y == null) return 1;
    return x.compareTo(y);
  }

  Future<void> _add(
    BuildContext context,
    Future<void> Function() reload,
  ) async {
    final api = Services.of(context).api;
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const _AddPersonDialog(),
    );
    if (result == null || !context.mounted) return;
    try {
      await api.addPerson(result.$1, result.$2);
      await reload();
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.needsConsent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            action: SnackBarAction(
              label: 'Privacy',
              onPressed: () => context.go('/privacy'),
            ),
          ),
        );
      } else {
        showMessage(context, e.message);
      }
    }
  }
}

class _AddPersonDialog extends StatefulWidget {
  const _AddPersonDialog();

  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final _name = TextEditingController();
  String _relation = 'child';

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add a family member'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _name,
          decoration: InputDecoration(labelText: tr('Name')),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _relation,
          decoration: InputDecoration(labelText: tr('Relation')),
          items: [
            for (final e in _relations.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _relation = v!),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
        onPressed: () {
          final name = _name.text.trim();
          if (name.isNotEmpty) Navigator.pop(context, (name, _relation));
        },
        child: const Text('Add'),
      ),
    ],
  );
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.person,
    required this.docs,
    required this.today,
  });

  final Person person;
  final List<Document> docs;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final p = person;
    final summary = docs.isEmpty
        ? 'No documents yet'
        : '${docs.length} document${docs.length == 1 ? '' : 's'}';
    return Card(
      child: ExpansionTile(
        key: Key('person-${p.id}'),
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: p.isSelf ? Palette.primarySoft : Palette.greySoft,
          foregroundColor: p.isSelf ? Palette.primary : Palette.grey,
          child: Text(p.name.isEmpty ? '?' : p.name[0].toUpperCase()),
        ),
        title: Text(
          p.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${p.isSelf ? 'You' : _relations[p.relation] ?? p.relation} · $summary',
        ),
        trailing: docs.isEmpty
            ? null
            : StatusPill.forUrgency(urgencyOf(docs.first, today)),
        children: [
          for (final d in docs)
            ListTile(
              dense: true,
              title: Text(d.name),
              subtitle: Text(
                d.hasNoExpiry
                    ? 'No expiry date'
                    : d.expiryDate == null
                    ? 'Expiry date needed'
                    : 'Expires ${formatDate(d.expiryDate!)}',
              ),
              trailing: StatusPill.forUrgency(urgencyOf(d, today)),
            ),
          ListTile(
            dense: true,
            leading: const Icon(Icons.add, size: 20),
            title: Text('Add a document for ${p.isSelf ? 'you' : p.name}'),
            onTap: () => context.go('/add'),
          ),
        ],
      ),
    );
  }
}
