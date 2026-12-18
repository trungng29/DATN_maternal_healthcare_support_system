import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:maternal_health_care/core/errors/api_exception.dart';
import 'package:maternal_health_care/core/network/json_response.dart';
import 'package:maternal_health_care/core/storage/session_storage.dart';
import 'package:maternal_health_care/features/auth/models/session.dart';

/// Auth requests use the same transport, but never recursively refresh.
class ApiClient {
  ApiClient({required String baseUrl, Dio? dio, SessionStorage? storage})
    : dio = dio ?? Dio(),
      _storage = storage ?? SecureSessionStorage(baseUrl) {
    this.dio.options = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
    );
  }

  final Dio dio;
  final SessionStorage _storage;
  Session? _session;
  Session? get session => _session;
  String? lastCleanupIssue;
  void recordCleanupIssue(String code) {
    lastCleanupIssue = code;
  }

  VoidCallback? onSessionExpired;
  Future<void> Function()? onSessionEnding;
  int _generation = 0;
  int get sessionRevision => _generation;
  Future<void>? _refreshing;
  Future<void> _storageQueue = Future<void>.value();

  Future<void> _persist(Session? session) {
    final operation = _storageQueue.then(
      (_) => session == null
          ? _storage.delete()
          : _storage.write(jsonEncode(session.toJson())),
    );
    // Keep future writes/deletes usable even when a platform storage call fails.
    _storageQueue = operation.then<void>((_) {}, onError: (Object _) {});
    return operation;
  }

  Future<void> restoreSession() async {
    final generation = _generation;
    final value = await _storage.read();
    if (generation != _generation || value == null) return;
    try {
      final restored = Session.fromJson(jsonObject(jsonDecode(value)));
      if (restored.user.role != 'PATIENT') {
        throw const FormatException('Wrong role');
      }
      _session = restored;
    } catch (_) {
      await clearSession();
    }
  }

  void _requireGeneration(int generation) {
    if (generation != _generation) {
      throw const ApiException('Phiên đăng nhập đã thay đổi.', status: 401);
    }
  }

  Future<void> acceptSession(Session session, {int? expectedRevision}) async {
    if (expectedRevision != null) _requireGeneration(expectedRevision);
    if (session.user.role != 'PATIENT') {
      throw const ApiException(
        'Ứng dụng này dành cho tài khoản bệnh nhân.',
        status: 403,
      );
    }
    final generation = ++_generation;
    _refreshing = null;
    _session = session;
    try {
      await _persist(session);
    } catch (_) {
      if (generation == _generation) await clearSession();
      throw const ApiException(
        'Không thể lưu phiên đăng nhập an toàn. Vui lòng thử lại.',
      );
    }
  }

  Future<void> clearSession({bool expired = false}) async {
    // Invalidate pending responses before waiting for native/device cleanup.
    final generation = ++_generation;
    _refreshing = null;
    await onSessionEnding?.call();
    if (generation != _generation) return;
    _session = null;
    if (expired) onSessionExpired?.call();
    await _persist(null);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    String? token,
    bool streaming = false,
    bool binary = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await dio.request<dynamic>(
        path,
        data: data is FormData ? data.clone() : data,
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          contentType: data is FormData
              ? Headers.multipartFormDataContentType
              : null,
          responseType: streaming
              ? ResponseType.stream
              : binary
              ? ResponseType.bytes
              : ResponseType.json,
          receiveTimeout: streaming ? Duration.zero : null,
          headers: {
            ...?headers,
            if (token != null) 'Authorization': 'Bearer $token',
            if (streaming) 'Accept': 'text/event-stream',
          },
        ),
      );
      return response.data;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> _performRefresh(int generation) async {
    final previous = _session;
    if (previous == null) {
      throw const ApiException('Vui lòng đăng nhập lại.', status: 401);
    }
    try {
      final body = await _send(
        'POST',
        '/auth/refresh',
        data: {'refreshToken': previous.refreshToken},
      );
      final next = Session.fromJson(jsonObject(body));
      if (generation != _generation) {
        throw const ApiException('Phiên đăng nhập đã thay đổi.', status: 401);
      }
      if (next.user.role != 'PATIENT' || next.user.id != previous.user.id) {
        throw const ApiException('Phiên đăng nhập không hợp lệ.', status: 401);
      }
      _session = next;
      try {
        await _persist(next);
      } catch (_) {
        throw const ApiException(
          'Không thể lưu phiên đăng nhập an toàn.',
          status: 401,
        );
      }
    } catch (error) {
      if (generation == _generation &&
          (error is! ApiException ||
              error.status == 401 ||
              error.code == 'INVALID_RESPONSE')) {
        await clearSession(expired: true);
      }
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final pending = _refreshing;
    if (pending != null) return pending;
    final future = _performRefresh(_generation);
    _refreshing = future;
    try {
      await future;
    } finally {
      if (identical(_refreshing, future)) _refreshing = null;
    }
  }

  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authenticated = true,
    bool retryUnauthorized = true,
    bool streaming = false,
    bool binary = false,
    CancelToken? cancelToken,
    Map<String, String>? headers,
  }) async {
    if (!authenticated) {
      return _send(
        method,
        path,
        data: data,
        query: query,
        streaming: streaming,
        binary: binary,
        cancelToken: cancelToken,
        headers: headers,
      );
    }
    final generation = _generation;
    final token = _session?.accessToken;
    if (token == null) {
      throw const ApiException('Vui lòng đăng nhập lại.', status: 401);
    }
    try {
      final result = await _send(
        method,
        path,
        data: data,
        query: query,
        token: token,
        streaming: streaming,
        binary: binary,
        cancelToken: cancelToken,
        headers: headers,
      );
      _requireGeneration(generation);
      return result;
    } on ApiException catch (error) {
      if (!retryUnauthorized ||
          error.status != 401 ||
          generation != _generation) {
        rethrow;
      }
      // Another request may already have replaced the expired token.
      if (_session?.accessToken == token) await _refresh();
      if (generation != _generation || _session == null) rethrow;
      try {
        final result = await _send(
          method,
          path,
          data: data,
          query: query,
          token: _session!.accessToken,
          streaming: streaming,
          binary: binary,
          cancelToken: cancelToken,
          headers: headers,
        );
        _requireGeneration(generation);
        return result;
      } on ApiException catch (retryError) {
        if (retryError.status == 401 && generation == _generation) {
          await clearSession(expired: true);
        }
        rethrow;
      }
    }
  }

  Future<void> logout() async {
    try {
      await _refreshing;
    } catch (_) {
      // A failed refresh must not prevent local logout.
      recordCleanupIssue('REFRESH_FAILED_DURING_LOGOUT');
    }
    final token = _session?.refreshToken;
    await clearSession();
    if (token != null) {
      try {
        await _send('POST', '/auth/logout', data: {'refreshToken': token});
      } on ApiException {
        // Local logout still succeeds when the server is unreachable.
        recordCleanupIssue('REMOTE_SESSION_REVOCATION_FAILED');
      }
    }
  }

  void close() => dio.close(force: true);
}
