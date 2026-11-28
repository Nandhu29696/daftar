import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/auth.dart';
import '../../widgets/common.dart';
import 'auth_widgets.dart';
import '../../app/l10n.dart';

/// A six-digit code box. Accepts digits only and submits on the sixth.
class CodeField extends StatelessWidget {
  const CodeField({super.key, required this.controller, this.onComplete});

  final TextEditingController controller;
  final VoidCallback? onComplete;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: TextInputType.number,
    autofillHints: const [AutofillHints.oneTimeCode],
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(6),
    ],
    textAlign: TextAlign.center,
    style: const TextStyle(fontSize: 24, letterSpacing: 8),
    decoration: InputDecoration(labelText: tr('6-digit code')),
    onChanged: (v) {
      if (v.length == 6) onComplete?.call();
    },
  );
}

/// After a password sign-in, when an authenticator app is set up. The router keeps the user
/// here until the code is right or they sign out.
class MfaCodeScreen extends StatefulWidget {
  const MfaCodeScreen({super.key});

  @override
  State<MfaCodeScreen> createState() => _MfaCodeScreenState();
}

class _MfaCodeScreenState extends State<MfaCodeScreen> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy) return;
    if (_code.text.length != 6) {
      setState(() => _error = 'Enter all 6 digits.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Services.of(context).auth.verifyMfaCode(_code.text);
    } on SignInException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
        _code.clear();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Enter your code',
    subtitle:
        'Open your authenticator app and type the 6-digit code for Daftar.',
    children: [
      CodeField(controller: _code, onComplete: _verify),
      ErrorText(_error),
      const SizedBox(height: 20),
      FilledButton(
        key: const Key('verify-code'),
        onPressed: _busy ? null : _verify,
        child: Text(_busy ? 'Checking…' : 'Continue'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => Services.of(context).auth.signOut(),
        child: const Text('Use another account'),
      ),
      const SizedBox(height: 12),
      const Text(
        'Lost the phone with your authenticator app? Ask the Daftar team to '
        'turn two-step sign-in off for your account.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Palette.muted, fontSize: 13),
      ),
    ],
  );
}

/// Privacy and data → Two-step sign-in: set up, or remove, an authenticator app.
class MfaSettingsScreen extends StatefulWidget {
  const MfaSettingsScreen({super.key});

  @override
  State<MfaSettingsScreen> createState() => _MfaSettingsScreenState();
}

class _MfaSettingsScreenState extends State<MfaSettingsScreen> {
  final _code = TextEditingController();
  late AuthService _auth;

  /// null while loading.
  bool? _enabled;
  MfaEnrolment? _enrolment;
  bool _busy = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auth = Services.of(context).auth;
    if (_enabled == null) _load();
  }

  @override
  void dispose() {
    final pending = _enrolment;
    if (pending != null) {
      // Leaving mid-set-up: don't keep a half-made factor around.
      _auth.cancelMfaEnrolment(pending.factorId);
    }
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final on = await _auth.hasAuthenticator();
    if (mounted) setState(() => _enabled = on);
  }

  Future<void> _run(Future<void> Function(AuthService auth) step) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await step(_auth);
    } on SignInException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() => _run((auth) async {
    final e = await auth.startMfaEnrolment();
    if (mounted) setState(() => _enrolment = e);
  });

  Future<void> _finish() async {
    final e = _enrolment;
    if (e == null || _busy) return;
    if (_code.text.length != 6) {
      setState(() => _error = 'Enter all 6 digits.');
      return;
    }
    await _run((auth) async {
      await auth.finishMfaEnrolment(e.factorId, _code.text);
      if (!mounted) return;
      setState(() {
        _enrolment = null;
        _enabled = true;
      });
      showMessage(context, 'Two-step sign-in is on.');
    });
    _code.clear();
  }

  Future<void> _cancel() => _run((auth) async {
    final e = _enrolment;
    if (e != null) await auth.cancelMfaEnrolment(e.factorId);
    if (mounted) setState(() => _enrolment = null);
  });

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Turn off two-step sign-in?'),
        content: const Text(
          'Anyone with your password could then open your documents.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it on'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Turn off'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run((auth) async {
      await auth.removeAuthenticator();
      if (!mounted) return;
      setState(() => _enabled = false);
      showMessage(context, 'Two-step sign-in is off.');
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Two-step sign-in')),
    body: SafeArea(
      child: switch ((_enabled, _enrolment)) {
        (null, _) => const Center(child: CircularProgressIndicator()),
        (_, final MfaEnrolment e) => _setUp(e),
        (true, _) => _on(),
        _ => _off(),
      },
    ),
  );

  // The error shows under the main button (or under the code box while setting up).
  Widget _page(List<Widget> children, {bool errorLast = true}) => ListView(
    padding: const EdgeInsets.all(20),
    children: [...children, if (errorLast) ErrorText(_error)],
  );

  Widget _off() => _page([
    const Text(
      'Add a second step when you sign in: a 6-digit code from an '
      'authenticator app such as Google Authenticator or Microsoft '
      'Authenticator. Your documents stay locked even if someone learns '
      'your password.',
      style: TextStyle(fontSize: 16),
    ),
    const SizedBox(height: 20),
    FilledButton(
      key: const Key('mfa-start'),
      onPressed: _busy ? null : _start,
      child: Text(_busy ? 'Starting…' : 'Set up an authenticator app'),
    ),
  ]);

  Widget _on() => _page([
    const ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.verified_user, color: Palette.primary),
      title: Text('Two-step sign-in is on'),
      subtitle: Text('We ask for a code from your authenticator app.'),
    ),
    const SizedBox(height: 12),
    OutlinedButton(
      key: const Key('mfa-remove'),
      onPressed: _busy ? null : _remove,
      child: const Text('Turn off'),
    ),
  ]);

  Widget _setUp(MfaEnrolment e) => _page(errorLast: false, [
    const Text(
      '1. In your authenticator app, add an account by scanning this code, '
      'or tap "Open in authenticator app" if it is on this phone.',
      style: TextStyle(fontSize: 16),
    ),
    const SizedBox(height: 16),
    Center(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(8),
        child: SvgPicture.string(e.qrSvg, width: 200, height: 200),
      ),
    ),
    const SizedBox(height: 8),
    TextButton.icon(
      icon: const Icon(Icons.open_in_new),
      label: const Text('Open in authenticator app'),
      onPressed: () async {
        final opened = await launchUrl(Uri.parse(e.uri));
        if (!opened && mounted) {
          showMessage(context, 'No authenticator app found. Copy the key.');
        }
      },
    ),
    TextButton.icon(
      icon: const Icon(Icons.copy),
      label: const Text('Copy the key to type it in'),
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: e.secret));
        if (mounted) showMessage(context, 'Key copied.');
      },
    ),
    const SizedBox(height: 16),
    const Text(
      '2. Type the 6-digit code the app shows for Daftar.',
      style: TextStyle(fontSize: 16),
    ),
    const SizedBox(height: 12),
    CodeField(controller: _code, onComplete: _finish),
    ErrorText(_error),
    const SizedBox(height: 20),
    FilledButton(
      key: const Key('mfa-finish'),
      onPressed: _busy ? null : _finish,
      child: Text(_busy ? 'Checking…' : 'Turn on'),
    ),
    TextButton(onPressed: _busy ? null : _cancel, child: const Text('Cancel')),
  ]);
}
