import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';
import '../../l10n/l10n.dart';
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
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.read(authProvider.notifier);
    final l = context.l10n;
    return _AuthScaffold(
      title: l.signIn,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _email0,
                decoration: InputDecoration(labelText: l.email),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: (v) => Validators.email(v, l),
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass,
                decoration: InputDecoration(labelText: l.password),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!_busy && _form.currentState!.validate()) {
                    _run(() => auth.login(_email0.text, _pass.text));
                  }
                },
                validator: (v) => Validators.required(v, l.passwordRequired),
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
                child: Text(_busy ? l.signingIn : l.signIn),
              ),
              TextButton(
                onPressed: () => context.push('/forgot'),
                child: Text(l.forgotPasswordQuestion),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (AppConfig.googleSignInEnabled)
          OutlinedButton(
            onPressed: _busy ? null : () => _run(auth.google),
            child: Text(l.continueWithGoogle),
          ),
        if (AuthRepository.appleSignInAvailable) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _busy ? null : () => _run(auth.apple),
            child: Text(l.continueWithApple),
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
          child: Text(l.newHereCreate),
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
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _AuthScaffold(
      title: l.createAccount,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _first,
                decoration: InputDecoration(labelText: l.firstName),
                validator: (v) => Validators.name(v, l),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _last,
                decoration: InputDecoration(labelText: l.lastName),
                validator: (v) => Validators.name(v, l),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _email0,
                decoration: InputDecoration(labelText: l.email),
                keyboardType: TextInputType.emailAddress,
                validator: (v) => Validators.email(v, l),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pass,
                decoration: InputDecoration(labelText: l.password),
                obscureText: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!_busy) _submit();
                },
                validator: (v) =>
                    (v == null || v.length < 8) ? l.minChars(8) : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? l.creating : l.createAccount),
              ),
            ],
          ),
        ),
      ],
    );
  }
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
      showMessage(context, context.l10n.validEmail);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).forgotPassword(_email0.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _AuthScaffold(
      title: l.resetPassword,
      children: _sent
          ? [
              // The server answers the same whether or not the account exists.
              Text(l.resetLinkSent),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.push('/reset-password'),
                child: Text(l.haveTheLink),
              ),
              TextButton(
                onPressed: _busy ? null : _submit,
                child: Text(l.sendAgain),
              ),
            ]
          : [
              TextField(
                controller: _email0,
                decoration: InputDecoration(labelText: l.email),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? l.sending : l.sendResetLink),
              ),
            ],
    );
  }
}
