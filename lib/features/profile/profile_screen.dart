import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../shared/widgets.dart';
import '../../shared/nav.dart';
import '../auth/auth_controller.dart';
import 'account_screens.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Widget _settings(BuildContext context) => IconButton(
    tooltip: context.l10n.settings,
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => context.push('/settings'),
  );

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.l10n.deleteAccountQuestion),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ctx.l10n.deleteAccountBody),
            const SizedBox(height: 16),
            TextField(
              controller: pass,
              obscureText: true,
              decoration: InputDecoration(
                labelText: ctx.l10n.deletePasswordLabel,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.l10n.keepAccount),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.l10n.deleteAccount),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(authProvider.notifier).deleteAccount(password: pass.text);
      if (context.mounted) showMessage(context, context.l10n.accountDeleted);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      showMessage(
        context,
        e.statusCode == 404 || e.statusCode == 405
            ? context.l10n.deletionUnavailable
            : e.message,
      );
    } catch (e) {
      if (context.mounted) showMessage(context, errorText(e, context));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.navProfile),
          actions: [_settings(context)],
        ),
        body: SignInPrompt(
          message: context.l10n.signInToManageProfile,
          onSignIn: () => goToLogin(context),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navProfile),
        actions: [_settings(context)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: UserAvatar(user),
            title: Text(user.fullName),
            subtitle: Text(user.email),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.insights_outlined),
            title: Text(context.l10n.dashboard),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/dashboard'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(context.l10n.editProfile),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/profile/edit'),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(context.l10n.changePassword),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/profile/password'),
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text(context.l10n.certificates),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/certificates'),
          ),
          ListTile(
            leading: const Icon(Icons.bookmark_border),
            title: Text(context.l10n.savedCourses),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/saved'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(context.l10n.signOut),
            onTap: () => ref.read(authProvider.notifier).logout(),
          ),
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              context.l10n.deleteAccount,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () => _deleteAccount(context, ref),
          ),
        ],
      ),
    );
  }
}
