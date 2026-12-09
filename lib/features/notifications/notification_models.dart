class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    this.actionUrl,
    this.createdAt,
  });
  final String id, title, message;
  final bool isRead;
  final String? actionUrl;
  final DateTime? createdAt;

  AppNotification copyWith({bool? isRead}) => AppNotification(
      id: id,
      title: title,
      message: message,
      isRead: isRead ?? this.isRead,
      actionUrl: actionUrl,
      createdAt: createdAt);

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as String,
        title: (j['title'] as String?) ?? '',
        message: (j['message'] as String?) ?? '',
        isRead: j['isRead'] == true || j['read'] == true,
        actionUrl: j['actionUrl'] as String?,
        createdAt: DateTime.tryParse('${j['createdAt']}'),
      );
}

/// `GET /notifications/unread-count` may return a bare number or an object.
int parseUnreadCount(dynamic d) {
  if (d is num) return d.toInt();
  if (d is Map) {
    final v = d['count'] ?? d['unreadCount'] ?? d['unread'];
    if (v is num) return v.toInt();
  }
  return 0;
}

/// Notifications carry **web** paths. Map them to app routes; `null` means
/// "no screen for this" (the item is just marked read).
String? routeForActionUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  var path = url;
  final uri = Uri.tryParse(url);
  if (uri != null && uri.hasScheme) path = uri.path;
  path = path.split('?').first;
  if (path.length > 1 && path.endsWith('/')) path = path.substring(0, path.length - 1);

  final lesson = RegExp(r'^/courses/[^/]+/lessons/([^/]+)$').firstMatch(path);
  if (lesson != null) return '/lesson/${lesson.group(1)}';
  final course = RegExp(r'^/(?:courses|dashboard/courses)/([^/]+)$').firstMatch(path);
  if (course != null) return '/course/${course.group(1)}';

  switch (path) {
    case '/dashboard/my-courses':
    case '/dashboard':
      return '/learning';
    case '/dashboard/certificates':
    case '/certificates':
      return '/certificates';
    case '/notifications':
    case '/dashboard/notifications':
      return '/notifications';
    case '/profile':
    case '/dashboard/profile':
      return '/profile';
  }
  return null;
}
