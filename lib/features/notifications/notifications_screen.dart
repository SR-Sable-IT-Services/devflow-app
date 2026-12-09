import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/widgets.dart';
import '../auth/auth_controller.dart';
import 'notification_models.dart';
import 'notification_repository.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(
      BuildContext context, WidgetRef ref, AppNotification n) async {
    final repo = ref.read(notificationRepositoryProvider);
    final route = routeForActionUrl(n.actionUrl);
    if (!n.isRead) {
      try {
        await repo.markRead(n.id);
      } catch (_) {}
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadCountProvider);
    }
    if (route != null && context.mounted) context.push(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).value == null) {
      return Scaffold(
          appBar: AppBar(title: const Text('Notifications')),
          body: SignInPrompt(
              message: 'Sign in to see your notifications.',
              onSignIn: () => context.push('/login')));
    }
    final list = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () async {
                try {
                  await ref.read(notificationRepositoryProvider).markAllRead();
                } catch (e) {
                  if (context.mounted) showMessage(context, errorText(e));
                }
                ref.invalidate(notificationsProvider);
                ref.invalidate(unreadCountProvider);
              },
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(unreadCountProvider);
          ref.invalidate(notificationsProvider);
          await ref.read(notificationsProvider.future);
        },
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              ErrorView(e, onRetry: () => ref.invalidate(notificationsProvider)),
          data: (l) => l.isEmpty
              ? ListView(children: const [
                  SizedBox(height: 120),
                  Center(child: Text('You are all caught up.')),
                ])
              : ListView.separated(
                  itemCount: l.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final n = l[i];
                    return ListTile(
                      leading: Icon(
                          n.isRead
                              ? Icons.notifications_none
                              : Icons.notifications_active,
                          color: n.isRead
                              ? null
                              : Theme.of(context).colorScheme.primary),
                      title: Text(n.title,
                          style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.w400 : FontWeight.w700)),
                      subtitle: Text(n.message),
                      onTap: () => _open(context, ref, n),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
