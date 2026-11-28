import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../data/auth.dart';
import '../../widgets/legal_links.dart';
import 'auth_widgets.dart';
import '../../app/l10n.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  /// Set once the confirmation email has gone out.
  String? _sentTo;

  @override
  void dispose() {
    for (final c in [_name, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _register() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final problem = name.isEmpty
        ? 'Enter your name.'
        : checkEmail(email) ?? checkNewPassword(_password.text, _confirm.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await Services.of(context).auth
          .register(name: name, email: email, password: _password.text);
      // signedIn: the router moves to Home by itself.
      if (result == RegisterResult.checkEmail && mounted) {
        setState(() => _sentTo = email);
      }
    } on SignInException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    if (sentTo != null) {
      return AuthScaffold(
        showBack: true,
        title: 'Check your email',
        subtitle:
            'We sent a link to $sentTo. Open it on this phone to finish '
            'creating your account.',
        children: [
          FilledButton(
            onPressed: () => context.go('/login'),
            child: const Text('Back to sign in'),
          ),
        ],
      );
    }
    return AuthScaffold(
      showBack: true,
      title: 'Create an account',
      subtitle:
          'Daftar keeps your residence documents in one place and tells you '
          'what to renew first.',
      children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: InputDecoration(labelText: tr('Your name')),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(labelText: tr('Email')),
        ),
        const SizedBox(height: 12),
        PasswordField(controller: _password, label: 'Password', isNew: true),
        const SizedBox(height: 12),
        PasswordField(
          controller: _confirm,
          label: 'Type the password again',
          isNew: true,
          onSubmitted: (_) => _register(),
        ),
        ErrorText(_error),
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('register'),
          onPressed: _busy ? null : _register,
          child: Text(_busy ? 'Creating…' : 'Create account'),
        ),
        const GoogleButton(),
        const AgreeNote(),
      ],
    );
  }
}
