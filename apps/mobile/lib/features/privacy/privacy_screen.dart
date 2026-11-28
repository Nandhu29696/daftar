import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/l10n.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../data/push.dart';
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
      appLanguage.value = me.language;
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
        'Document photos leave your phone only if you allow it below. '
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
      const _RemindersCard(),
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
                'Removes your account and all documents, plans and family '
                'members from Daftar. This can\'t be undone.',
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
      OutlinedButton.icon(
        key: const Key('open-permissions'),
        icon: const Icon(Icons.verified_user_outlined),
        onPressed: () => context.push('/permissions'),
        label: const Text('What Daftar may do'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        key: const Key('open-activity'),
        icon: const Icon(Icons.history),
        onPressed: () => context.push('/activity'),
        label: const Text('Activity: what Daftar did'),
      ),
      const SizedBox(height: 8),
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
        onPressed: () => signOutEverywhere(context),
        child: const Text('Sign out'),
      ),
      const LegalLinks(),
    ],
  );
}

/// Signing out also stops reminders to this phone, so the next account doesn't get them.
Future<void> signOutEverywhere(BuildContext context) async {
  final services = Services.of(context);
  try {
    await services.push.turnOff();
  } on Object {
    // Offline or already gone: the server drops dead phones when it next sends.
  }
  await services.auth.signOut();
}

/// Renewal reminders on this phone (D-051). Hidden where push isn't available (web).
class _RemindersCard extends StatefulWidget {
  const _RemindersCard();

  @override
  State<_RemindersCard> createState() => _RemindersCardState();
}

class _RemindersCardState extends State<_RemindersCard> {
  late PushService _push;
  bool? _on;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _push = Services.of(context).push;
    if (_on == null && _push.available) _load();
  }

  Future<void> _load() async {
    bool on;
    try {
      on = await _push.isOn();
    } on Object {
      on = false;
    }
    if (mounted) setState(() => _on = on);
  }

  Future<void> _set(bool value) async {
    setState(() => _busy = true);
    try {
      if (value) {
        final ok = await _push.turnOn();
        if (!ok && mounted) {
          showMessage(
            context,
            'Notifications are blocked for Daftar. Allow them in your phone settings.',
          );
        }
        if (mounted) setState(() => _on = ok);
      } else {
        await _push.turnOff();
        if (mounted) setState(() => _on = false);
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _test() async {
    try {
      await _push.sendTest();
      if (mounted) {
        showMessage(context, 'Sent. It should arrive in a few seconds.');
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_push.available) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                key: const Key('reminders'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Renewal reminders'),
                subtitle: const Text(
                  'A notification on this phone when a renewal is due. '
                  'It never shows document numbers or names.',
                ),
                value: _on ?? false,
                onChanged: _busy || _on == null ? null : _set,
              ),
              if (_on ?? false)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: _test,
                    child: const Text('Send a test reminder'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
