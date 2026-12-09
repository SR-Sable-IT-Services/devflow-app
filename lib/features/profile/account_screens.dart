import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/nav.dart';
import '../../shared/validators.dart';
import '../../shared/widgets.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_models.dart';
import 'photo_picker.dart';
import 'profile_repository.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar(this.user, {super.key, this.radius = 28});
  final AuthUser user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initial = Text(
      user.firstName.isEmpty ? '?' : user.firstName[0].toUpperCase(),
      style: TextStyle(fontSize: radius * 0.8),
    );
    return Semantics(
      label: 'Profile photo of ${user.fullName}',
      image: true,
      child: ExcludeSemantics(
        child: CircleAvatar(
          radius: radius,
          // Shows the initial while loading and if the image cannot load.
          backgroundImage: user.avatarUrl == null
              ? null
              : NetworkImage(user.avatarUrl!),
          onBackgroundImageError: user.avatarUrl == null ? null : (_, _) {},
          child: initial,
        ),
      ),
    );
  }
}

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileState();
}

class _EditProfileState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  // Created in initState (not lazily): a lazy controller first touched in
  // dispose() would read `ref` on an unmounted element and crash.
  late final TextEditingController _first, _last;
  bool _busy = false, _photoBusy = false;

  @override
  void initState() {
    super.initState();
    _first = TextEditingController();
    _last = TextEditingController();
  }

  bool _seeded = false;

  /// Fills the fields once, from the first signed-in user we see (the
  /// session may still be restoring when this screen opens).
  void _seed(AuthUser? u) {
    if (_seeded || u == null) return;
    _seeded = true;
    _first.text = u.firstName;
    _last.text = u.lastName;
  }

  bool get _changed {
    final u = ref.read(authProvider).value;
    return u != null &&
        (_first.text.trim() != u.firstName || _last.text.trim() != u.lastName);
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final u = await ref
          .read(profileRepositoryProvider)
          .updateName(_first.text, _last.text);
      ref.read(authProvider.notifier).setUser(u);
      if (mounted) {
        showMessage(context, 'Profile updated');
        context.pop();
      }
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changePhoto() async {
    setState(() => _photoBusy = true);
    try {
      final photo = await ref.read(photoPickerProvider).pick();
      if (photo == null) return; // cancelled
      final u = await ref
          .read(profileRepositoryProvider)
          .uploadAvatar(photo.filename, photo.bytes);
      ref.read(authProvider.notifier).setUser(u);
      if (mounted) showMessage(context, 'Photo updated');
    } catch (e) {
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value;
    _seed(user);
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit profile')),
        body: SignInPrompt(
          message: 'Sign in to edit your profile.',
          onSignIn: () => goToLogin(context),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: UserAvatar(user, radius: 48)),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: _photoBusy ? null : _changePhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(_photoBusy ? 'Uploading…' : 'Change photo'),
            ),
          ),
          const SizedBox(height: 16),
          Form(
            key: _form,
            onChanged: () => setState(() {}),
            child: Column(
              children: [
                TextFormField(
                  controller: _first,
                  decoration: const InputDecoration(labelText: 'First name'),
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.givenName],
                  validator: Validators.name,
                  autovalidateMode: AutovalidateMode.onUnfocus,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _last,
                  decoration: const InputDecoration(labelText: 'Last name'),
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.familyName],
                  validator: Validators.name,
                  autovalidateMode: AutovalidateMode.onUnfocus,
                ),
                const SizedBox(height: 16),
                // Email cannot be changed through the API.
                TextFormField(
                  initialValue: user.email,
                  enabled: false,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    helperText: 'Your email cannot be changed here.',
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: (_busy || !_changed) ? null : _save,
                  child: Text(_busy ? 'Saving…' : 'Save changes'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordState();
}

class _ChangePasswordState extends ConsumerState<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .changePassword(_current.text, _next.text);
      if (mounted) {
        showMessage(context, 'Password changed');
        context.pop();
      }
    } catch (e) {
      // e.g. "Current password is incorrect"
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Change password')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _current,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
                validator: (v) =>
                    Validators.required(v, 'Current password is required'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _next,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: const InputDecoration(
                  labelText: 'New password',
                  helperText: '8 to 100 characters',
                ),
                validator: Validators.newPassword,
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                ),
                validator: Validators.matches(() => _next.text),
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Signed in with Google or Apple and never set a password? '
                  'Use "Forgot password" on the sign-in screen to create one.',
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Saving…' : 'Change password'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Opened from the emailed link (`/reset-password?token=...`) or by pasting
/// the link or token. The token is single use and valid for 30 minutes.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.token});
  final String? token;
  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _token = TextEditingController(text: widget.token ?? '');
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _token.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(parseResetToken(_token.text)!, _next.text);
      if (mounted) {
        showMessage(context, 'Password reset. Sign in with your new password.');
        context.go('/login');
      }
    } catch (e) {
      // "Reset token has expired. Please request a new password reset."
      if (mounted) showMessage(context, errorText(e, context));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Reset password')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              if (widget.token == null) ...[
                TextFormField(
                  controller: _token,
                  decoration: const InputDecoration(
                    labelText: 'Reset link or code from your email',
                  ),
                  validator: (v) => parseResetToken(v ?? '') == null
                      ? 'Paste the link from the email, or its code'
                      : null,
                  autovalidateMode: AutovalidateMode.onUnfocus,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _next,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: const InputDecoration(
                  labelText: 'New password',
                  helperText: '8 to 100 characters',
                ),
                validator: Validators.newPassword,
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                ),
                validator: Validators.matches(() => _next.text),
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Saving…' : 'Reset password'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
