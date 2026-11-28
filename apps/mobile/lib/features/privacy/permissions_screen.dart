import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// E-020: by default every step waits for approval. The user may let simple, private steps
/// go ahead on their own. Messages, payments and sharing always ask (enforced by the server
/// and the database too).
class PermissionsScreen extends StatelessWidget {
  const PermissionsScreen({super.key});

  static const kinds = [
    ('reminder', 'Reminders', 'Only on your phone'),
    ('checklist', 'Checklists', 'What to have ready'),
    ('calendar_event', 'Calendar entries', 'Added to your own calendar'),
  ];

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('What Daftar may do')),
      body: LoadView<Me>(
        load: api.getMe,
        builder: (context, me, reload) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            const Text(
              'By default every step waits for your approval. You can let simple, '
              'private steps go ahead on their own. This applies to new steps; you can '
              'still reject them.',
              style: TextStyle(color: Palette.muted, fontSize: 15, height: 1.4),
            ),
            const SizedBox(height: 14),
            const _Label('Can go ahead without asking'),
            Card(
              child: Column(
                children: [
                  for (final (kind, title, sub) in kinds)
                    SwitchListTile(
                      key: Key('auto-$kind'),
                      title: Text(title),
                      subtitle: Text(sub),
                      value: me.autoApprove.contains(kind),
                      onChanged: (on) async {
                        final next = {...me.autoApprove};
                        on ? next.add(kind) : next.remove(kind);
                        try {
                          await api.updateMe(autoApprove: next);
                          await reload();
                        } on ApiException catch (e) {
                          if (context.mounted) showMessage(context, e.message);
                        }
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const _Label('Always asks you first'),
            const Card(
              child: Column(
                children: [
                  _Locked('Messages to anyone else'),
                  _Locked('Anything that costs money'),
                  _Locked('Sharing your documents'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => context.push('/activity'),
              child: const Text('See everything Daftar did'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: Palette.muted,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
      ),
    ),
  );
}

class _Locked extends StatelessWidget {
  const _Locked(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.lock_outline, color: Palette.muted),
    title: Text(text),
  );
}
