import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.body,
  });

  final String message;
  final int? statusCode;
  final dynamic body;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;

  @override
  String toString() => message;
}

class UnauthorizedException extends ApiException {
  UnauthorizedException({
    super.message = 'Session expired. Please sign in again.',
    super.body,
  }) : super(statusCode: 401);
}

class ForbiddenException extends ApiException {
  ForbiddenException({
    super.message = 'Access Restricted',
    super.body,
  }) : super(statusCode: 403);
}

typedef TokenProvider = Future<String?> Function();
typedef UnauthorizedCallback = Future<void> Function();

class ApiClient {
  ApiClient({
    http.Client? httpClient,
    this.tokenProvider,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 30),
  }) : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;
  TokenProvider? tokenProvider;
  UnauthorizedCallback? onUnauthorized;
  final Duration timeout;

  String? _inMemoryToken;
  String? _csrfToken;
  bool _handlingUnauthorized = false;

  void setToken(String? token) {
    _inMemoryToken = token;
  }

  void _captureCsrf(http.Response response) {
    final headerToken =
        response.headers['x-csrf-token'] ?? response.headers['x-xsrf-token'];
    if (headerToken != null && headerToken.trim().isNotEmpty) {
      _csrfToken = headerToken.trim();
      return;
    }
    final setCookie = response.headers['set-cookie'];
    if (setCookie != null) {
      final match = RegExp(r'XSRF-TOKEN=([^;]+)').firstMatch(setCookie);
      if (match != null && match.group(1) != null) {
        _csrfToken = match.group(1)!.trim();
      }
    }
  }

  Future<String?> _resolveToken() async {
    if (_inMemoryToken != null && _inMemoryToken!.isNotEmpty) {
      return _inMemoryToken;
    }
    if (tokenProvider != null) {
      final token = await tokenProvider!();
      _inMemoryToken = token;
      return token;
    }
    return null;
  }

  Future<Map<String, String>> _buildHeaders({
    required bool requiresAuth,
    Map<String, String>? extraHeaders,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (requiresAuth) {
      final token = await _resolveToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    if (_csrfToken != null && _csrfToken!.isNotEmpty) {
      headers['X-CSRF-Token'] = _csrfToken!;
      headers['X-XSRF-TOKEN'] = _csrfToken!;
      headers['Cookie'] = 'XSRF-TOKEN=$_csrfToken';
    }
    if (extraHeaders != null) {
      headers.addAll(extraHeaders);
    }
    return headers;
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    final uri = AppConfig.buildUri(path, query);
    final resolvedHeaders =
        await _buildHeaders(requiresAuth: requiresAuth, extraHeaders: headers);
    return _send(
      () => _httpClient.get(uri, headers: resolvedHeaders).timeout(timeout),
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    final uri = AppConfig.buildUri(path, query);
    final resolvedHeaders =
        await _buildHeaders(requiresAuth: requiresAuth, extraHeaders: headers);
    return _send(
      () => _httpClient
          .post(
            uri,
            headers: resolvedHeaders,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(timeout),
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    final uri = AppConfig.buildUri(path, query);
    final resolvedHeaders =
        await _buildHeaders(requiresAuth: requiresAuth, extraHeaders: headers);
    return _send(
      () => _httpClient
          .put(
            uri,
            headers: resolvedHeaders,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(timeout),
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    final uri = AppConfig.buildUri(path, query);
    final resolvedHeaders =
        await _buildHeaders(requiresAuth: requiresAuth, extraHeaders: headers);
    return _send(
      () => _httpClient
          .patch(
            uri,
            headers: resolvedHeaders,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(timeout),
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> delete(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool requiresAuth = true,
    Map<String, String>? headers,
  }) async {
    final uri = AppConfig.buildUri(path, query);
    final resolvedHeaders =
        await _buildHeaders(requiresAuth: requiresAuth, extraHeaders: headers);
    return _send(
      () => _httpClient
          .delete(
            uri,
            headers: resolvedHeaders,
            body: body == null ? null : jsonEncode(body),
          )
          .timeout(timeout),
      requiresAuth: requiresAuth,
    );
  }

  Future<dynamic> _send(
    Future<http.Response> Function() request, {
    required bool requiresAuth,
  }) async {
    try {
      final response = await request();
      return await _processResponse(response, requiresAuth: requiresAuth);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        message: 'Request timed out. Please check your connection and try again.',
      );
    } on SocketException {
      throw ApiException(
        message: 'Unable to reach server. Please check your internet connection.',
      );
    } on http.ClientException catch (e) {
      throw ApiException(message: 'Network error: ${e.message}');
    }
  }

  Future<dynamic> _processResponse(
    http.Response response, {
    required bool requiresAuth,
  }) async {
    _captureCsrf(response);
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = response.body;
      }
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      return decoded;
    }

    final extractedMessage = _extractErrorMessage(decoded, status);

    if (status == 401) {
      if (requiresAuth && onUnauthorized != null && !_handlingUnauthorized) {
        _handlingUnauthorized = true;
        try {
          _inMemoryToken = null;
          await onUnauthorized!();
        } finally {
          _handlingUnauthorized = false;
        }
      }
      throw UnauthorizedException(
        message: extractedMessage.isNotEmpty
            ? extractedMessage
            : 'Session expired. Please sign in again.',
        body: decoded,
      );
    }

    if (status == 403) {
      throw ForbiddenException(
        message: extractedMessage.isNotEmpty
            ? 'Access Restricted: $extractedMessage'
            : 'Access Restricted',
        body: decoded,
      );
    }

    if (status == 404 && extractedMessage.isEmpty) {
      throw ApiException(
        message:
            'Server returned 404 (Not Found). The backend URL may be inactive or rotated — verify the Server URL.',
        statusCode: 404,
        body: decoded,
      );
    }

    throw ApiException(
      message: extractedMessage.isNotEmpty
          ? extractedMessage
          : 'Request failed with status $status',
      statusCode: status,
      body: decoded,
    );
  }

  String _extractErrorMessage(dynamic decoded, int status) {
    if (decoded is Map) {
      for (final key in ['error', 'message', 'detail', 'msg']) {
        final val = decoded[key];
        if (val is String && val.trim().isNotEmpty) {
          return val.trim();
        }
      }
    } else if (decoded is String && decoded.trim().isNotEmpty) {
      final trimmed = decoded.trim();
      if (!trimmed.startsWith('<!DOCTYPE') && !trimmed.startsWith('<html')) {
        return trimmed;
      }
    }
    return status == 403 ? 'Access Restricted' : '';
  }

  /// Helper to unwrap API list responses regardless of whether the server
  /// returns a raw JSON array or an object envelope like `{ data: [...] }`,
  /// `{ items: [...] }`, `{ list: [...] }`, or `{ <domainKey>: [...] }`.
  static List<Map<String, dynamic>> extractList(
    dynamic payload, {
    List<String> preferredKeys = const [],
  }) {
    if (payload == null) return const [];
    if (payload is List) {
      return payload
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      final keysToCheck = [
        ...preferredKeys,
        'data',
        'items',
        'records',
        'results',
        'list',
        'rows',
      ];
      for (final key in keysToCheck) {
        final candidate = map[key];
        if (candidate is List) {
          return candidate
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      // Fallback: if map has a single list entry of maps
      for (final value in map.values) {
        if (value is List) {
          final maps = value
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          if (maps.isNotEmpty || value.isEmpty) {
            return maps;
          }
        }
      }
    }
    return const [];
  }

  static Map<String, dynamic> extractMap(
    dynamic payload, {
    List<String> preferredKeys = const [],
  }) {
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      for (final key in [...preferredKeys, 'data', 'item', 'record', 'result']) {
        final candidate = map[key];
        if (candidate is Map) {
          return Map<String, dynamic>.from(candidate);
        }
      }
      return map;
    }
    return const {};
  }
}
