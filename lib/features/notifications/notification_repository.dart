import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/paging.dart';
import '../../core/providers.dart';
import '../auth/auth_controller.dart';
import 'notification_models.dart';

class NotificationRepository {
  NotificationRepository(this._api);
  final ApiClient _api;

  Future<PageResult<AppNotification>> page(int page) async => parsePage(
    await _api.get('/notifications', query: {'page': page, 'size': 20}),
    AppNotification.fromJson,
  );

  Future<int> unreadCount() async =>
      parseUnreadCount(await _api.get('/notifications/unread-count'));

  Future<void> markRead(String id) => _api.patch('/notifications/$id/read');
  Future<void> markAllRead() => _api.patch('/notifications/read-all');
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(apiClientProvider)),
);

/// 0 while signed out. Invalidate to refresh (the shell does so on app resume
/// and every few minutes: the socket is cookie-only, so no live push yet).
final unreadCountProvider = FutureProvider<int>((ref) async {
  if (ref.watch(authProvider).value == null) return 0;
  try {
    return await ref.watch(notificationRepositoryProvider).unreadCount();
  } catch (_) {
    return 0; // a badge must never show an error
  }
});

class NotificationsPaged extends PagedNotifier<AppNotification> {
  @override
  Future<PageResult<AppNotification>> fetchPage(int page) =>
      ref.read(notificationRepositoryProvider).page(page);
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsPaged, PagedState<AppNotification>>(
      NotificationsPaged.new,
    );
