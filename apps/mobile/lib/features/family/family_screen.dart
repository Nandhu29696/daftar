import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

const _relations = {
  'spouse': 'Spouse',
  'child': 'Child',
  'parent': 'Parent',
  'domestic_worker': 'Domestic worker',
  'other': 'Other',
};

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) => LoadView<List<Person>>(
    load: Services.of(context).api.listPeople,
    builder: (context, people, reload) => ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final p in people) ...[
          Card(
            child: ListTile(
              minVerticalPadding: 12,
              leading: CircleAvatar(
                backgroundColor: p.isSelf
                    ? Palette.primarySoft
                    : Palette.greySoft,
                foregroundColor: p.isSelf ? Palette.primary : Palette.grey,
                child: Text(p.name.isEmpty ? '?' : p.name[0].toUpperCase()),
              ),
              title: Text(
                p.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                p.isSelf ? 'You' : _relations[p.relation] ?? p.relation,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () => _add(context, reload),
          icon: const Icon(Icons.add),
          label: const Text('Add a family member'),
        ),
      ],
    ),
  );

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
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _relation,
          decoration: const InputDecoration(labelText: 'Relation'),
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
