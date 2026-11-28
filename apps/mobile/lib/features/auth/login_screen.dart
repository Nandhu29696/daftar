import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../data/auth.dart';
import 'auth_widgets.dart';
import '../../app/l10n.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Services.of(context).auth
          .signIn(_email.text.trim(), _password.text);
    } on SignInException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Sign in',
    subtitle: 'Your documents, what to renew, and in what order.',
    children: [
      TextField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: InputDecoration(labelText: tr('Email')),
      ),
      const SizedBox(height: 12),
      PasswordField(
        controller: _password,
        label: 'Password',
        onSubmitted: (_) => _signIn(),
      ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton(
          onPressed: () => context.push('/forgot-password'),
          child: const Text('Forgot password?'),
        ),
      ),
      ErrorText(_error),
      const SizedBox(height: 12),
      FilledButton(
        key: const Key('sign-in'),
        onPressed: _busy ? null : _signIn,
        child: Text(_busy ? 'Signing in…' : 'Sign in'),
      ),
      const GoogleButton(),
      const SizedBox(height: 20),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('New to Daftar?'),
          TextButton(
            onPressed: () => context.push('/register'),
            child: const Text('Create an account'),
          ),
        ],
      ),
    ],
  );
}
