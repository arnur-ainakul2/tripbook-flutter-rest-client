import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/ui/state_views.dart';
import 'auth_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email is required';
    final at = text.indexOf('@');
    if (at <= 0 || !text.substring(at).contains('.')) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if ((value ?? '').length < 8) return 'At least 8 characters';
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<AuthModel>().signIn(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthModel>();
    final theme = Theme.of(context);
    final error = auth.error;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(theme),
                    const SizedBox(height: 32),
                    _emailField(),
                    const SizedBox(height: 16),
                    _passwordField(),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        apiMessage(error),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 24),
                    _submitButton(auth),
                    const SizedBox(height: 12),
                    Text(
                      'Any email and an 8+ character password. '
                      'Type wrongpass to see the 401 path.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeData theme) => Column(
    children: [
      Icon(Icons.auto_stories, size: 72, color: theme.colorScheme.primary),
      const SizedBox(height: 16),
      Text(
        'Spine',
        textAlign: TextAlign.center,
        style: theme.textTheme.headlineMedium,
      ),
      Text(
        'Your personal reading shelf.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyMedium,
      ),
    ],
  );

  Widget _emailField() => TextFormField(
    controller: _email,
    keyboardType: TextInputType.emailAddress,
    textInputAction: TextInputAction.next,
    autocorrect: false,
    validator: _validateEmail,
    decoration: const InputDecoration(
      labelText: 'Email',
      prefixIcon: Icon(Icons.mail_outline),
      border: OutlineInputBorder(),
    ),
  );

  Widget _passwordField() => TextFormField(
    controller: _password,
    obscureText: _obscure,
    textInputAction: TextInputAction.done,
    validator: _validatePassword,
    onFieldSubmitted: (_) => _submit(),
    decoration: InputDecoration(
      labelText: 'Password',
      prefixIcon: const Icon(Icons.lock_outline),
      border: const OutlineInputBorder(),
      suffixIcon: IconButton(
        onPressed: () => setState(() => _obscure = !_obscure),
        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
      ),
    ),
  );

  Widget _submitButton(AuthModel auth) => FilledButton(
    onPressed: auth.busy ? null : _submit,
    child: auth.busy
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Text('Sign in'),
  );
}
