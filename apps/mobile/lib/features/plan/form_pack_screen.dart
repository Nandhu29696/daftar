import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// E-012: the answers the official renewal form asks for, copied from the person's own
/// documents, with the official link. Daftar never fills in or submits the form.
class FormPackScreen extends StatelessWidget {
  const FormPackScreen({super.key, required this.documentId, this.title});

  final String documentId;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('Form answers')),
      body: LoadView<FormPack>(
        load: () => api.formPack(documentId),
        builder: (context, pack, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
              title ?? pack.service,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            _Note(
              icon: Icons.lock_outline,
              text: pack.never.isEmpty
                  ? 'You fill in and submit the form yourself.'
                  : pack.never,
            ),
            const SizedBox(height: 16),
            const _Heading('Copy into the form'),
            Card(
              child: Column(
                children: [
                  for (final (i, f) in pack.fields.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      dense: true,
                      title: Text(
                        f.label,
                        style: const TextStyle(
                          color: Palette.muted,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: Text(
                        f.value ?? 'Not in Daftar yet',
                        style: TextStyle(
                          fontSize: 16,
                          color: f.value == null ? Palette.muted : null,
                          fontStyle: f.value == null ? FontStyle.italic : null,
                        ),
                      ),
                      trailing: f.value == null
                          ? null
                          : IconButton(
                              key: Key('copy-${f.label}'),
                              tooltip: 'Copy ${f.label}',
                              icon: const Icon(Icons.copy, size: 20),
                              onPressed: () =>
                                  _copy(context, f.label, f.value!),
                            ),
                    ),
                  ],
                ],
              ),
            ),
            if (pack.links.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _Heading('Apply on the official service'),
              for (final l in pack.links)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.open_in_new),
                    title: Text(l.label),
                    subtitle: Text(
                      l.verified ? 'Official page, checked by Daftar' : 'Official site; Daftar has not checked the exact page yet',
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () => launchUrl(
                      Uri.parse(l.url),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ),
            ],
            if (pack.haveReady.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _Heading('Have ready'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final h in pack.haveReady)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('•  '),
                              Expanded(child: Text(h)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (pack.callScript != null) ...[
              const SizedBox(height: 16),
              const _Heading('If you call'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pack.callScript!,
                        style: const TextStyle(height: 1.4),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          key: const Key('copy-script'),
                          onPressed: () =>
                              _copy(context, 'Call script', pack.callScript!),
                          icon: const Icon(Icons.copy, size: 18),
                          label: const Text('Copy'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            for (final n in pack.notes) ...[
              const SizedBox(height: 10),
              _Note(icon: Icons.info_outline, text: n),
            ],
          ],
        ),
      ),
    );
  }

  static Future<void> _copy(
    BuildContext context,
    String label,
    String value,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) showMessage(context, '$label copied');
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: Palette.muted),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
            color: Palette.muted,
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}
