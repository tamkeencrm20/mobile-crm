import 'dart:async';

import 'package:dio/dio.dart';

import '../../models/user.dart';
import 'auth_store.dart';

/// Where the API lives.
///
/// Overridable at build time so a debug build can be pointed at a laptop:
///   flutter run --dart-define=API_URL=http://10.0.2.2:5000
///
/// Note for the Android emulator: localhost is the emulator itself, and the
/// host machine is 10.0.2.2.
const String apiOrigin = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://server-crm-production-091cc2fa.up.railway.app',
);

/// An error with a message worth showing someone.
class ApiException implements Exception {
  ApiException(this.message, {this.code, this.statusCode, this.details});

  final String message;

  /// The server's own error code, e.g. DUPLICATE_LEAD — the thing to branch
  /// on. Never branch on the message: it is written for a human and changes.
  final String? code;
  final int? statusCode;
  final Map<String, dynamic>? details;

  bool get isNetwork => statusCode == null;

  @override
  String toString() => message;
}

/// The HTTP client the whole app goes through.
///
/// Beyond plain fetching it does two things, both copied in behaviour from
/// `client/src/lib/api.js` so the two clients age the same way:
///
///   1. attaches the access token to every request
///   2. refreshes it once on a 401 and replays the failed request, so a
///      15-minute expiry is invisible to the person using the app
class ApiClient {
  ApiClient({required AuthStore store, Dio? dio, Dio? refreshDio})
      // The lint asks for `required this._store`, which Dart does not permit:
      // a named parameter cannot bind a private field. Assigning a public
      // `store` parameter to it is the usual way round that.
      // ignore: prefer_initializing_formals
      : _store = store,
        _dio = dio ?? Dio(),
        // The refresh call deliberately uses a second, bare client. Sending it
        // through the main one would put it back through the interceptor
        // below, so a failing refresh would try to refresh itself.
        _refreshDio = refreshDio ?? Dio() {
    _dio.options
      ..baseUrl = '$apiOrigin/api'
      ..connectTimeout = const Duration(seconds: 20)
      ..receiveTimeout = const Duration(seconds: 30)
      ..headers['Content-Type'] = 'application/json'
      // Let non-2xx through to the error handler rather than to Dio's own
      // throwing, so every failure takes one path.
      ..validateStatus = (status) => status != null && status < 500;

    _refreshDio.options
      ..baseUrl = '$apiOrigin/api'
      ..connectTimeout = const Duration(seconds: 20)
      ..headers['Content-Type'] = 'application/json';

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _store.current?.accessToken;
          if (token != null) options.headers['Authorization'] = 'Bearer $token';
          handler.next(options);
        },
        onResponse: (response, handler) async {
          final status = response.statusCode ?? 0;
          if (status < 400) return handler.next(response);

          final body = response.data;
          final error = body is Map<String, dynamic> ? body['error'] : null;
          final code = error is Map<String, dynamic> ? error['code'] as String? : null;

          // A wrong password is a 401 too. Refreshing on it would burn the
          // refresh token answering a question the server already settled.
          final expired = status == 401 && code != 'BAD_CREDENTIALS';
          final alreadyRetried = response.requestOptions.extra['retried'] == true;

          if (expired && !alreadyRetried) {
            final replay = await _refreshAndReplay(response.requestOptions);
            if (replay != null) return handler.resolve(replay);
          }

          return handler.reject(
            DioException(
              requestOptions: response.requestOptions,
              response: response,
              error: _toApiException(response),
              type: DioExceptionType.badResponse,
            ),
          );
        },
        onError: (err, handler) {
          // Transport-level: no network, DNS failure, timeout.
          handler.reject(
            DioException(
              requestOptions: err.requestOptions,
              response: err.response,
              error: ApiException('NETWORK', code: 'NETWORK'),
              type: err.type,
            ),
          );
        },
      ),
    );
  }

  final Dio _dio;
  final Dio _refreshDio;
  final AuthStore _store;

  /// Called when a refresh fails for good, so the app can return to sign-in.
  void Function()? onSessionLost;

  /// The refresh in flight, if any.
  ///
  /// While one is running every other 401 waits on it instead of starting its
  /// own. A dashboard that loads six panels at once would otherwise fire six
  /// refreshes, and each one rotating the refresh token invalidates the five
  /// behind it — the session dies precisely when the app is busiest.
  Future<String?>? _refreshing;

  Future<Response<dynamic>?> _refreshAndReplay(RequestOptions original) async {
    final token = await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
    if (token == null) return null;

    original.headers['Authorization'] = 'Bearer $token';
    original.extra['retried'] = true;
    try {
      return await _dio.fetch<dynamic>(original);
    } catch (_) {
      return null;
    }
  }

  Future<String?> _refresh() async {
    final session = _store.current;
    if (session == null) return null;

    try {
      final res = await _refreshDio.post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': session.refreshToken},
      );
      final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      final next = Session(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
        user: data['user'] is Map<String, dynamic>
            ? User.fromJson(data['user'] as Map<String, dynamic>)
            : session.user,
      );
      await _store.save(next);
      return next.accessToken;
    } catch (_) {
      await _store.clear();
      onSessionLost?.call();
      return null;
    }
  }

  ApiException _toApiException(Response<dynamic> response) {
    final body = response.data;
    final error = body is Map<String, dynamic> ? body['error'] : null;
    if (error is Map<String, dynamic>) {
      return ApiException(
        (error['message'] ?? 'Request failed').toString(),
        code: error['code'] as String?,
        statusCode: response.statusCode,
        details: error['details'] as Map<String, dynamic>?,
      );
    }
    return ApiException('Request failed', statusCode: response.statusCode);
  }

  // --- The shape every call site uses --------------------------------------
  //
  // Each returns the `data` field of the envelope the API always wraps
  // responses in, because no caller has ever wanted the envelope itself.

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) =>
      _unwrap<T>(_dio.get<dynamic>(path, queryParameters: query));

  Future<T> post<T>(String path, {Object? body}) =>
      _unwrap<T>(_dio.post<dynamic>(path, data: body));

  Future<T> patch<T>(String path, {Object? body}) =>
      _unwrap<T>(_dio.patch<dynamic>(path, data: body));

  Future<T> delete<T>(String path) => _unwrap<T>(_dio.delete<dynamic>(path));

  /// The raw response, for the few endpoints whose envelope matters —
  /// a paginated list carries its total beside the rows.
  Future<Map<String, dynamic>> raw(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.get<dynamic>(path, queryParameters: query);
      return (res.data as Map<String, dynamic>?) ?? const {};
    } on DioException catch (err) {
      throw err.error is ApiException ? err.error as ApiException : ApiException('Request failed');
    }
  }

  Future<T> _unwrap<T>(Future<Response<dynamic>> call) async {
    try {
      final res = await call;
      final body = res.data;
      if (body is Map<String, dynamic>) return body['data'] as T;
      return body as T;
    } on DioException catch (err) {
      throw err.error is ApiException ? err.error as ApiException : ApiException('Request failed');
    }
  }
}
