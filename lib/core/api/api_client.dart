import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../storage/token_store.dart';
import 'api_exception.dart';

/// Talks to the Dev Flow backend in **Bearer mode**: it never sends
/// `X-Requested-With`, so the server returns tokens in the JSON body.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required this.tokens,
    this.onSessionExpired,
    HttpClientAdapter? adapter,
  }) : dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 15),
           receiveTimeout: const Duration(seconds: 30),
           headers: {'Accept': 'application/json'},
         ),
       ),
       _refreshDio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 15),
           receiveTimeout: const Duration(seconds: 30),
         ),
       ) {
    if (adapter != null) {
      dio.httpClientAdapter = adapter;
      _refreshDio.httpClientAdapter = adapter;
    }
    dio.interceptors.add(
      InterceptorsWrapper(onRequest: _attachToken, onError: _refreshOn401),
    );
  }

  final Dio dio;
  final Dio _refreshDio; // no interceptors: avoids refresh loops
  final TokenStore tokens;
  final void Function()? onSessionExpired;

  Future<bool>? _refreshing; // one shared refresh; other requests wait on it

  static bool _isAuthPath(String path) => path.contains('/auth/');

  Future<void> _attachToken(
    RequestOptions o,
    RequestInterceptorHandler h,
  ) async {
    if (!_isAuthPath(o.path)) {
      final t = await tokens.read();
      if (t != null) o.headers['Authorization'] = 'Bearer ${t.access}';
    }
    h.next(o);
  }

  Future<void> _refreshOn401(DioException e, ErrorInterceptorHandler h) async {
    final o = e.requestOptions;
    final retried = o.extra['retried'] == true;
    if (e.response?.statusCode != 401 || _isAuthPath(o.path) || retried) {
      return h.next(e);
    }
    final ok = await (_refreshing ??= _doRefresh().whenComplete(() {
      _refreshing = null;
    }));
    if (!ok) return h.next(e);
    try {
      o.extra['retried'] = true;
      // A FormData can only be sent once; the retry needs a fresh copy.
      if (o.data is FormData) o.data = (o.data as FormData).clone();
      final t = await tokens.read();
      if (t != null) o.headers['Authorization'] = 'Bearer ${t.access}';
      h.resolve(await dio.fetch(o));
    } on DioException catch (err) {
      h.next(err);
    }
  }

  Future<bool> _doRefresh() async {
    final t = await tokens.read();
    if (t == null) return false;
    try {
      final r = await _refreshDio.post(
        '/auth/refresh',
        data: {'refreshToken': t.refresh},
      );
      final d = (r.data as Map)['data'] as Map;
      await tokens.write(
        Tokens(
          d['accessToken'] as String,
          (d['refreshToken'] as String?) ?? t.refresh,
        ),
      );
      return true;
    } on DioException {
      await tokens.clear();
      onSessionExpired?.call();
      return false;
    }
  }

  // ---- envelope helpers: { success, message, data, errorCode } ----

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get(path, queryParameters: query));

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) => _send(() => dio.post(path, data: body, queryParameters: query));

  /// multipart/form-data upload (avatar).
  Future<dynamic> postForm(String path, FormData form) =>
      _send(() => dio.post(path, data: form));

  Future<dynamic> put(String path, {Object? body}) =>
      _send(() => dio.put(path, data: body));

  Future<dynamic> patch(String path, {Object? body}) =>
      _send(() => dio.patch(path, data: body));

  Future<dynamic> delete(String path, {Object? body}) =>
      _send(() => dio.delete(path, data: body));

  /// Binary download (e.g. certificate PDF). Auth and refresh still apply.
  ///
  /// With [expectContentType], anything else (the server answers JSON for
  /// errors, even on binary endpoints) is raised as an [ApiException] instead
  /// of being returned as if it were the file.
  Future<List<int>> getBytes(String path, {String? expectContentType}) async {
    try {
      final r = await dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = r.data ?? const <int>[];
      final type = r.headers.value('content-type') ?? '';
      if (expectContentType != null && !type.startsWith(expectContentType)) {
        var message = 'Could not download the file.';
        try {
          final j = jsonDecode(utf8.decode(bytes));
          if (j is Map && j['message'] is String) {
            message = j['message'] as String;
          }
        } catch (_) {}
        throw ApiException(message, statusCode: r.statusCode);
      }
      return bytes;
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  Future<dynamic> _send(Future<Response> Function() call) async {
    try {
      return unwrap((await call()).data);
    } on DioException catch (e) {
      throw toApiException(e);
    }
  }

  static dynamic unwrap(dynamic body) {
    if (body is Map && body['success'] == false) {
      throw ApiException(
        (body['message'] as String?) ?? 'Something went wrong.',
        errorCode: body['errorCode'] as String?,
      );
    }
    return body is Map ? body['data'] : body;
  }

  static ApiException toApiException(DioException e) {
    final code = e.response?.statusCode;
    final body = e.response?.data;
    if (body is Map && body['errorCode'] == 'INVALID_CREDENTIALS') {
      return ApiException(
        'Email or password is incorrect.',
        kind: ApiErrorKind.badCredentials,
        errorCode: 'INVALID_CREDENTIALS',
        statusCode: code,
      );
    }
    if (body is Map && body['errorCode'] == 'AUTHENTICATION_FAILED') {
      return ApiException(
        'This account is locked or inactive. Please contact support.',
        kind: ApiErrorKind.accountLocked,
        errorCode: 'AUTHENTICATION_FAILED',
        statusCode: code,
      );
    }
    if (body is Map && body['message'] is String) {
      return ApiException(
        body['message'] as String,
        errorCode: body['errorCode'] as String?,
        statusCode: code,
      );
    }
    if (code == 429) {
      return ApiException(
        'Too many requests. Please try again in a moment.',
        kind: ApiErrorKind.rateLimited,
        errorCode: 'TOO_MANY_REQUESTS',
        statusCode: code,
      );
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return ApiException(
        'No connection. Check your internet and try again.',
        kind: ApiErrorKind.offline,
      );
    }
    return ApiException(
      'Something went wrong. Please try again.',
      statusCode: code,
    );
  }
}

/// Paged endpoints return `{content, page, size, totalElements, ...}`; some
/// list endpoints return a bare array. Accept both.
List<Map<String, dynamic>> asObjectList(dynamic data) {
  final raw = data is Map
      ? (data['content'] as List? ?? const [])
      : (data as List? ?? const []);
  return raw.cast<Map<String, dynamic>>();
}
