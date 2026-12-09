import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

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
      label: context.l10n.profilePhotoOf(user.fullName),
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
        showMessage(context, context.l10n.profileUpdated);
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
      if (mounted) showMessage(context, context.l10n.photoUpdated);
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
        appBar: AppBar(title: Text(context.l10n.editProfile)),
        body: SignInPrompt(
          message: context.l10n.signInToEditProfile,
          onSignIn: () => goToLogin(context),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.editProfile)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: UserAvatar(user, radius: 48)),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: _photoBusy ? null : _changePhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(
                _photoBusy ? context.l10n.uploading : context.l10n.changePhoto,
              ),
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
                  decoration: InputDecoration(
                    labelText: context.l10n.firstName,
                  ),
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.givenName],
                  validator: Validators.name,
                  autovalidateMode: AutovalidateMode.onUnfocus,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _last,
                  decoration: InputDecoration(labelText: context.l10n.lastName),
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
                  decoration: InputDecoration(
                    labelText: context.l10n.email,
                    helperText: context.l10n.emailCannotChange,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: (_busy || !_changed) ? null : _save,
                  child: Text(
                    _busy ? context.l10n.saving : context.l10n.saveChanges,
                  ),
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
        showMessage(context, context.l10n.passwordChanged);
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
    appBar: AppBar(title: Text(context.l10n.changePassword)),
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
                decoration: InputDecoration(
                  labelText: context.l10n.currentPassword,
                ),
                validator: (v) => Validators.required(
                  v,
                  context.l10n.currentPasswordRequired,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _next,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: context.l10n.newPassword,
                  helperText: context.l10n.passwordHelper,
                ),
                validator: Validators.newPassword,
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.l10n.confirmNewPassword,
                ),
                validator: Validators.matches(() => _next.text),
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(context.l10n.socialNoPassword),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(
                  _busy ? context.l10n.saving : context.l10n.changePassword,
                ),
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
        showMessage(context, context.l10n.passwordResetDone);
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
    appBar: AppBar(title: Text(context.l10n.resetPassword)),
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
                  decoration: InputDecoration(
                    labelText: context.l10n.resetLinkLabel,
                  ),
                  validator: (v) => parseResetToken(v ?? '') == null
                      ? context.l10n.pasteLinkHint
                      : null,
                  autovalidateMode: AutovalidateMode.onUnfocus,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _next,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: context.l10n.newPassword,
                  helperText: context.l10n.passwordHelper,
                ),
                validator: Validators.newPassword,
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirm,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.l10n.confirmNewPassword,
                ),
                validator: Validators.matches(() => _next.text),
                autovalidateMode: AutovalidateMode.onUnfocus,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(
                  _busy ? context.l10n.saving : context.l10n.resetPassword,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
