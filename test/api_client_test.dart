import 'dart:convert';
import 'dart:typed_data';

import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/api/api_exception.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Scripted adapter: records requests, answers from [handler].
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  final ResponseBody Function(RequestOptions) handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? cancel,
  ) async {
    requests.add(o);
    return handler(o);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody json200(Object data) => ResponseBody.fromString(
  jsonEncode({'success': true, 'message': 'Success', 'data': data}),
  200,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

ResponseBody status(int code, [Object? body]) => ResponseBody.fromString(
  jsonEncode(body ?? {'success': false, 'message': 'x'}),
  code,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

void main() {
  test('unwraps the envelope and never sends X-Requested-With', () async {
    final a = FakeAdapter((_) => json200({'hello': 'world'}));
    final c = ApiClient(
      baseUrl: 'https://x/api/v1',
      tokens: MemoryTokenStore(),
      adapter: a,
    );
    expect(await c.get('/ping'), {'hello': 'world'});
    expect(a.requests.single.headers.containsKey('X-Requested-With'), isFalse);
  });

  test('error envelope becomes ApiException with the server message', () async {
    final a = FakeAdapter(
      (_) => status(404, {
        'success': false,
        'message': 'Course not found',
        'errorCode': 'NOT_FOUND',
      }),
    );
    final c = ApiClient(
      baseUrl: 'https://x/api/v1',
      tokens: MemoryTokenStore(),
      adapter: a,
    );
    expect(
      () => c.get('/courses/zzz'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', 'Course not found')
            .having((e) => e.statusCode, 'status', 404),
      ),
    );
  });

  test('adds Bearer token, but not on /auth/ calls', () async {
    final store = MemoryTokenStore()..write(const Tokens('acc', 'ref'));
    final a = FakeAdapter((_) => json200({}));
    final c = ApiClient(baseUrl: 'https://x/api/v1', tokens: store, adapter: a);
    await c.get('/users/me');
    await c.post('/auth/login', body: {});
    expect(a.requests[0].headers['Authorization'], 'Bearer acc');
    expect(a.requests[1].headers.containsKey('Authorization'), isFalse);
  });

  test(
    'concurrent 401s trigger ONE refresh, then each request retries once',
    () async {
      final store = MemoryTokenStore()..write(const Tokens('old', 'ref'));
      var refreshCalls = 0;
      final a = FakeAdapter((o) {
        if (o.path.endsWith('/auth/refresh')) {
          refreshCalls++;
          return json200({'accessToken': 'new', 'refreshToken': 'ref'});
        }
        return o.headers['Authorization'] == 'Bearer new'
            ? json200({'ok': true})
            : status(401);
      });
      final c = ApiClient(
        baseUrl: 'https://x/api/v1',
        tokens: store,
        adapter: a,
      );
      final r = await Future.wait([c.get('/a'), c.get('/b'), c.get('/c')]);
      expect(r, everyElement({'ok': true}));
      expect(refreshCalls, 1);
      expect((await store.read())!.access, 'new');
    },
  );

  test('failed refresh clears tokens and signals session expiry', () async {
    final store = MemoryTokenStore()..write(const Tokens('old', 'ref'));
    var expired = false;
    final a = FakeAdapter((_) => status(401));
    final c = ApiClient(
      baseUrl: 'https://x/api/v1',
      tokens: store,
      adapter: a,
      onSessionExpired: () => expired = true,
    );
    await expectLater(c.get('/a'), throwsA(isA<ApiException>()));
    expect(expired, isTrue);
    expect(await store.read(), isNull);
  });
}
