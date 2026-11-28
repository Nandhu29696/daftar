import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../data/auth.dart';
import '../../widgets/common.dart';
import 'auth_widgets.dart';
import '../../app/l10n.dart';

/// Step 1 of a reset: ask for the email and send the link.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    final problem = checkEmail(email);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Services.of(context).auth.sendPasswordReset(email);
      if (mounted) setState(() => _sent = true);
    } on SignInException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _sent
      ? AuthScaffold(
          showBack: true,
          title: 'Check your email',
          subtitle:
              'If there is an account for ${_email.text.trim()}, a link to '
              'choose a new password is on its way. Open it on this phone.',
          children: [
            FilledButton(
              onPressed: () => context.go('/login'),
              child: const Text('Back to sign in'),
            ),
          ],
        )
      : AuthScaffold(
          showBack: true,
          title: 'Forgot your password?',
          subtitle: 'We will email you a link to choose a new one.',
          children: [
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(labelText: tr('Email')),
              onSubmitted: (_) => _send(),
            ),
            ErrorText(_error),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('send-reset'),
              onPressed: _busy ? null : _send,
              child: Text(_busy ? 'Sending…' : 'Send link'),
            ),
          ],
        );
}

/// Step 2 of a reset: the app was opened from the emailed link. The router keeps the user
/// here until a new password is saved.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = checkNewPassword(_password.text, _confirm.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Services.of(context).auth.setNewPassword(_password.text);
      // The router leaves this screen once recovery ends.
      messenger.showSnackBar(
        const SnackBar(content: Text('Password changed.')),
      );
    } on SignInException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Choose a new password',
    subtitle: 'You opened a reset link. Pick a password you have not used here before.',
    children: [
      PasswordField(controller: _password, label: 'New password', isNew: true),
      const SizedBox(height: 12),
      PasswordField(
        controller: _confirm,
        label: 'Type it again',
        isNew: true,
        onSubmitted: (_) => _save(),
      ),
      ErrorText(_error),
      const SizedBox(height: 20),
      FilledButton(
        key: const Key('save-new-password'),
        onPressed: _busy ? null : _save,
        child: Text(_busy ? 'Saving…' : 'Save password'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => Services.of(context).auth.signOut(),
        child: const Text('Cancel and sign out'),
      ),
    ],
  );
}

/// For a signed-in user, from Privacy and data → Change password.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_current, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final problem = _current.text.isEmpty
        ? 'Enter your current password.'
        : checkNewPassword(_password.text, _confirm.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Services.of(context).auth
          .changePassword(current: _current.text, next: _password.text);
      if (!mounted) return;
      showMessage(context, 'Password changed.');
      context.pop();
    } on SignInException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Change password')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PasswordField(controller: _current, label: 'Current password'),
              const SizedBox(height: 12),
              PasswordField(
                controller: _password,
                label: 'New password',
                isNew: true,
              ),
              const SizedBox(height: 12),
              PasswordField(
                controller: _confirm,
                label: 'Type it again',
                isNew: true,
                onSubmitted: (_) => _save(),
              ),
              ErrorText(_error),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('change-password'),
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Saving…' : 'Change password'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
