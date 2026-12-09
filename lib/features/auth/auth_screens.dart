import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';
import '../../shared/nav.dart';
import '../../shared/validators.dart';
import '../../shared/widgets.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';

class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: ListView(padding: const EdgeInsets.all(24), children: children),
    ),
  );
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.from});

  /// Where to return after signing in (see `goToLogin`).
  final String? from;
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email0 = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
      if (mounted) context.go(safeReturnPath(widget.from));
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.read(authProvider.notifier);
    return _AuthScaffold(
      title: 'Sign in',
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _email0,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                validator: (v) => Validators.required(v, 'Password'),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () {
                        if (_form.currentState!.validate()) {
                          _run(() => auth.login(_email0.text, _pass.text));
                        }
                      },
                child: Text(_busy ? 'Signing in…' : 'Sign in'),
              ),
              TextButton(
                onPressed: () => context.push('/forgot'),
                child: const Text('Forgot password?'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (AppConfig.googleSignInEnabled)
          OutlinedButton(
            onPressed: _busy ? null : () => _run(auth.google),
            child: const Text('Continue with Google'),
          ),
        if (AuthRepository.appleSignInAvailable) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _busy ? null : () => _run(auth.apple),
            child: const Text('Continue with Apple'),
          ),
        ],
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => context.push(
            Uri(
              path: '/register',
              queryParameters: {if (widget.from != null) 'from': widget.from!},
            ).toString(),
          ),
          child: const Text('New here? Create an account'),
        ),
      ],
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.from});
  final String? from;
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterState();
}

class _RegisterState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email0 = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authProvider.notifier)
          .register(
            firstName: _first.text,
            lastName: _last.text,
            email: _email0.text,
            password: _pass.text,
          );
      if (mounted) context.go(safeReturnPath(widget.from));
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    title: 'Create account',
    children: [
      Form(
        key: _form,
        child: Column(
          children: [
            TextFormField(
              controller: _first,
              decoration: const InputDecoration(labelText: 'First name'),
              validator: Validators.name,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _last,
              decoration: const InputDecoration(labelText: 'Last name'),
              validator: Validators.name,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _email0,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pass,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
              validator: (v) => (v == null || v.length < 8)
                  ? 'Use at least 8 characters'
                  : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Creating…' : 'Create account'),
            ),
          ],
        ),
      ),
    ],
  );
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotState();
}

class _ForgotState extends ConsumerState<ForgotPasswordScreen> {
  final _email0 = TextEditingController();
  bool _busy = false, _sent = false;

  @override
  void dispose() {
    _email0.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (Validators.email(_email0.text) != null) {
      showMessage(context, 'Enter a valid email');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_email0.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) showMessage(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthScaffold(
    title: 'Reset password',
    children: _sent
        ? [
            // The server answers the same whether or not the account exists.
            const Text(
              'If that email has an account, we have sent a reset link. '
              'It works once and expires in 30 minutes.',
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => context.push('/reset-password'),
              child: const Text('I have the link'),
            ),
            TextButton(
              onPressed: _busy ? null : _submit,
              child: const Text('Send it again'),
            ),
          ]
        : [
            TextField(
              controller: _email0,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Sending…' : 'Send reset link'),
            ),
          ],
  );
}
