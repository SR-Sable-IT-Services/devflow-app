import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/nav.dart';
import '../../shared/paged_list.dart';
import '../../shared/states.dart';
import '../../shared/widgets.dart';
import '../auth/auth_controller.dart';
import 'notification_models.dart';
import 'notification_repository.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
  ) async {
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
        appBar: AppBar(title: Text(context.l10n.notifications)),
        body: SignInPrompt(
          message: context.l10n.signInToSeeNotifications,
          onSignIn: () => goToLogin(context),
        ),
      );
    }
    final list = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.notifications),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () async {
                try {
                  await ref.read(notificationRepositoryProvider).markAllRead();
                } catch (e) {
                  if (context.mounted) {
                    showMessage(context, errorText(e, context));
                  }
                }
                ref.invalidate(notificationsProvider);
                ref.invalidate(unreadCountProvider);
              },
              child: Text(context.l10n.markAllRead),
            ),
        ],
      ),
      body: list.when(
        loading: () => const SkeletonList(height: 72),
        error: (e, _) =>
            ErrorState(e, onRetry: () => ref.invalidate(notificationsProvider)),
        data: (page) => PagedListView<AppNotification>(
          state: page,
          padding: EdgeInsets.zero,
          separator: 0,
          onRefresh: () async {
            ref.invalidate(unreadCountProvider);
            ref.invalidate(notificationsProvider);
            await ref.read(notificationsProvider.future);
          },
          onLoadMore: () => ref.read(notificationsProvider.notifier).loadMore(),
          empty: EmptyState(
            icon: Icons.notifications_none,
            message: context.l10n.allCaughtUp,
          ),
          itemBuilder: (context, n) => ListTile(
            leading: Icon(
              n.isRead ? Icons.notifications_none : Icons.notifications_active,
              color: n.isRead ? null : Theme.of(context).colorScheme.primary,
            ),
            title: Text(
              n.title,
              style: TextStyle(
                fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w700,
              ),
            ),
            subtitle: Text(n.message),
            onTap: () => _open(context, ref, n),
          ),
        ),
      ),
    );
  }
}
