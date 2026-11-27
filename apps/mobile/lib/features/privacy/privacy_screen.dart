import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/legal_links.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => LoadView<Me>(
    load: Services.of(context).api.getMe,
    builder: (context, me, _) => _PrivacyBody(me: me),
  );
}

class _PrivacyBody extends StatefulWidget {
  const _PrivacyBody({required this.me});
  final Me me;

  @override
  State<_PrivacyBody> createState() => _PrivacyBodyState();
}

class _PrivacyBodyState extends State<_PrivacyBody> {
  late Me _me = widget.me;
  bool _confirmDelete = false;

  Future<void> _update({String? language, bool? server, bool? family}) async {
    try {
      final me = await Services.of(context).api.updateMe(
        language: language,
        consentServerProcessing: server,
        consentFamilyData: family,
      );
      setState(() => _me = me);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _deleteEverything() async {
    final services = Services.of(context);
    try {
      await services.api.deleteMe();
      await services.auth.signOut();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    // Bottom space so the last buttons clear the floating "+" button.
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
    children: [
      const Text(
        'Documents are read on your phone unless you allow otherwise. '
        'ID numbers and names never go into our logs.',
        style: TextStyle(color: Palette.muted, fontSize: 15, height: 1.4),
      ),
      const SizedBox(height: 14),
      Card(
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Read documents on our server'),
              subtitle: const Text(
                'Faster and better with Arabic. Off: reading stays on this phone.',
              ),
              value: _me.consentServerProcessing,
              onChanged: (v) => _update(server: v),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            SwitchListTile(
              title: const Text("Keep family members' documents"),
              subtitle: const Text(
                'Needed to plan renewals for your spouse and children.',
              ),
              value: _me.consentFamilyData,
              onChanged: (v) => _update(family: v),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Language',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'ar', label: Text('العربية')),
                ],
                selected: {_me.language},
                onSelectionChanged: (s) => _update(language: s.first),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Delete everything',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              const Text(
                'Removes all documents, plans and family members from Daftar. This can\'t be undone.',
                style: TextStyle(color: Palette.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              if (!_confirmDelete)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: Palette.red),
                  onPressed: () => setState(() => _confirmDelete = true),
                  child: const Text('Delete all my data'),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _confirmDelete = false),
                        child: const Text('Keep my data'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Palette.red,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _deleteEverything,
                        child: const Text('Delete'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      if (Services.of(context).auth.email case final email?)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            'Signed in as $email',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Palette.muted),
          ),
        ),
      OutlinedButton(
        onPressed: () => context.push('/account/mfa'),
        child: const Text('Two-step sign-in'),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () => context.push('/account/password'),
        child: const Text('Change password'),
      ),
      TextButton(
        onPressed: () => Services.of(context).auth.signOut(),
        child: const Text('Sign out'),
      ),
      const LegalLinks(),
    ],
  );
}
