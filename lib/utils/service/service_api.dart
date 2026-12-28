import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:life_pilot/auth/auth_session_guard.dart';
import 'package:life_pilot/auth/offline_network_boundary.dart';

typedef AccessTokenProvider = String? Function();

class ServiceApiException implements Exception {
  final String path;
  final int? statusCode;
  final String message;

  const ServiceApiException({
    required this.path,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() {
    final status = statusCode == null ? '' : ' (HTTP $statusCode)';
    return 'ServiceApiException$status for "$path": $message';
  }
}

class ServiceApi {
  final String baseUrl;
  final Duration timeout;
  final AccessTokenProvider? accessTokenProvider;
  final List<String>? allowedPathPrefixes;
  final http.Client _client;

  ServiceApi(
    this.baseUrl, {
    this.timeout = const Duration(seconds: 20),
    this.accessTokenProvider,
    this.allowedPathPrefixes,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Uri buildUri(String path) {
    if (OfflineNetworkBoundary.active) {
      throw const ServiceApiException(
        path: 'offline',
        message: 'Cloud request blocked during offline use',
      );
    }
    final normalizedBaseUrl = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    if (allowedPathPrefixes != null &&
        (!allowedPathPrefixes!.any(normalizedPath.startsWith) ||
            normalizedPath.contains('..') ||
            normalizedPath.contains('%') ||
            normalizedPath.contains('\\') ||
            normalizedPath.contains('://'))) {
      throw ArgumentError.value(
        path,
        'path',
        'This backend is reserved for stock operations',
      );
    }

    final uri = Uri.parse('$normalizedBaseUrl/$normalizedPath');
    if (!uri.hasAuthority || (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw ServiceApiException(
        path: normalizedPath,
        message: 'The service endpoint is not configured',
      );
    }
    return uri;
  }

  Map<String, String> _headers(String? bearerToken) {
    final providedToken = bearerToken?.trim();
    final fallbackToken = accessTokenProvider?.call()?.trim();
    final normalizedToken = providedToken != null && providedToken.isNotEmpty
        ? providedToken
        : fallbackToken;

    return {
      'Content-Type': 'application/json',
      if (normalizedToken != null && normalizedToken.isNotEmpty)
        'Authorization': 'Bearer $normalizedToken',
    };
  }

  Future<dynamic> get(String path, {String? bearerToken}) async {
    late final http.Response res;

    try {
      res = await _client
          .get(buildUri(path), headers: _headers(bearerToken))
          .timeout(timeout);
    } on TimeoutException {
      throw ServiceApiException(
        path: path,
        message: 'Request timed out after ${timeout.inSeconds} seconds',
      );
    }

    return _decodeResponse(path, res);
  }

  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    String? bearerToken,
    Duration? requestTimeout,
    bool persistentConnection = true,
  }) async {
    final effectiveTimeout = requestTimeout ?? timeout;
    late final http.Response res;

    try {
      if (persistentConnection) {
        res = await _client
            .post(
              buildUri(path),
              headers: _headers(bearerToken),
              body: jsonEncode(body),
            )
            .timeout(effectiveTimeout);
      } else {
        final request = http.Request('POST', buildUri(path))
          ..headers.addAll(_headers(bearerToken))
          ..body = jsonEncode(body)
          ..persistentConnection = false;
        res = await (() async => http.Response.fromStream(
          await _client.send(request),
        ))().timeout(effectiveTimeout);
      }
    } on TimeoutException {
      throw ServiceApiException(
        path: path,
        message:
            'Request timed out after ${effectiveTimeout.inSeconds} seconds',
      );
    }

    return _decodeResponse(path, res);
  }

  Future<dynamic> postWithRetry(
    String path,
    Map<String, dynamic> body, {
    String? bearerToken,
    bool persistentConnection = true,
    int maxAttempts = 3,
    Duration initialDelay = const Duration(seconds: 1),
  }) async {
    if (maxAttempts < 1) {
      throw ArgumentError.value(
        maxAttempts,
        'maxAttempts',
        'must be at least 1',
      );
    }

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await post(
          path,
          body,
          bearerToken: bearerToken,
          persistentConnection: persistentConnection,
        );
      } on http.ClientException {
        if (attempt == maxAttempts) rethrow;
      } on ServiceApiException catch (error) {
        final isTransient =
            error.statusCode == null ||
            error.statusCode == 502 ||
            error.statusCode == 503 ||
            error.statusCode == 504;
        if (!isTransient || attempt == maxAttempts) rethrow;
      }

      await Future<void>.delayed(initialDelay * (1 << (attempt - 1)));
    }

    throw StateError('Retry loop completed without a response');
  }

  dynamic _decodeResponse(String path, http.Response res) {
    if (res.statusCode != 200) {
      AuthSessionGuard.reportHttpFailure(
        source: buildUri(path).toString(),
        statusCode: res.statusCode,
        responseBody: res.body,
      );
      throw ServiceApiException(
        path: path,
        statusCode: res.statusCode,
        message: res.body,
      );
    }

    try {
      return jsonDecode(res.body);
    } on FormatException {
      throw ServiceApiException(
        path: path,
        statusCode: res.statusCode,
        message: 'Invalid JSON response',
      );
    }
  }
}
