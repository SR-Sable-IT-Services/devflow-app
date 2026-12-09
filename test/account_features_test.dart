import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/api/api_exception.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/auth/auth_repository.dart';
import 'package:devflow_academy/features/certificates/certificates.dart';
import 'package:devflow_academy/features/notifications/notification_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'api_client_test.dart' show FakeAdapter, json200, status;

void main() {
  group('notification action urls map to app routes', () {
    test('known web paths', () {
      expect(routeForActionUrl('/dashboard/my-courses'), '/learning');
      expect(routeForActionUrl('/courses/java-basics'), '/course/java-basics');
      expect(routeForActionUrl('/courses/java-basics/lessons/abc-1'),
          '/lesson/abc-1');
      expect(routeForActionUrl('/dashboard/certificates'), '/certificates');
      expect(routeForActionUrl('https://devflowacademy.com/courses/x?utm=1'),
          '/course/x');
      expect(routeForActionUrl('/courses/x/'), '/course/x');
    });
    test('unknown or empty paths give no route', () {
      expect(routeForActionUrl(null), isNull);
      expect(routeForActionUrl(''), isNull);
      expect(routeForActionUrl('/admin/users'), isNull);
    });
  });

  test('unread count accepts a number or an object', () {
    expect(parseUnreadCount(4), 4);
    expect(parseUnreadCount({'count': 7}), 7);
    expect(parseUnreadCount({'unreadCount': 2}), 2);
    expect(parseUnreadCount(null), 0);
  });

  test('notification parses read flag and date', () {
    final n = AppNotification.fromJson({
      'id': 'n1',
      'title': 'Hi',
      'message': 'm',
      'isRead': true,
      'createdAt': '2026-12-08T10:00:00'
    });
    expect(n.isRead, isTrue);
    expect(n.createdAt!.year, 2026);
    expect(n.copyWith(isRead: false).isRead, isFalse);
  });

  test('certificate parsing tolerates field names; verify link uses the site',
      () {
    final c = Certificate.fromJson({
      'certificateNumber': 'DFA-123',
      'courseName': 'Java',
      'issueDate': '2026-12-01T00:00:00'
    });
    expect(c.courseTitle, 'Java');
    expect(c.verifyUrl, endsWith('/verify/DFA-123'));
  });

  test('getBytes returns the PDF bytes with the Bearer token', () async {
    final store = MemoryTokenStore()..write(const Tokens('acc', 'ref'));
    final a = FakeAdapter((_) => ResponseBody.fromBytes([37, 80, 68, 70], 200));
    final api = ApiClient(baseUrl: 'https://x', tokens: store, adapter: a);
    expect(await api.getBytes('/certificates/DFA-1'), [37, 80, 68, 70]);
    expect(a.requests.single.headers['Authorization'], 'Bearer acc');
  });

  test('deleteAccount sends DELETE /users/me and clears tokens', () async {
    final store = MemoryTokenStore()..write(const Tokens('acc', 'ref'));
    final a = FakeAdapter((_) => json200(<String, Object>{}));
    final repo = AuthRepository(
        ApiClient(baseUrl: 'https://x', tokens: store, adapter: a), store);
    await repo.deleteAccount(password: 'pw');
    expect(a.requests.single.method, 'DELETE');
    expect(a.requests.single.path, '/users/me');
    expect(a.requests.single.data, {'password': 'pw'});
    expect(await store.read(), isNull);
  });

  test('a failed deletion keeps the session and exposes the status', () async {
    final store = MemoryTokenStore()..write(const Tokens('acc', 'ref'));
    final a = FakeAdapter((_) => status(404, {'success': false, 'message': 'x'}));
    final repo = AuthRepository(
        ApiClient(baseUrl: 'https://x', tokens: store, adapter: a), store);
    await expectLater(
        repo.deleteAccount(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)));
    expect(await store.read(), isNotNull);
  });
}
