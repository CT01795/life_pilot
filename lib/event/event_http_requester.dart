import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class EventHttpRequester {
  EventHttpRequester({
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
    this.retryDelay = const Duration(milliseconds: 500),
    this.maxAttempts = 2,
    this.followRedirects = true,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  final Duration retryDelay;
  final int maxAttempts;
  final bool followRedirects;

  void close() => _client.close();

  Future<http.Response> get(Uri uri, {Map<String, String>? headers}) {
    return _send(
      () => followRedirects
          ? _client.get(uri, headers: headers)
          : _sendWithoutRedirects('GET', uri, headers: headers),
    );
  }

  Future<http.Response> getBounded(Uri uri, {required int maxBytes}) {
    return _send(() async {
      final request = http.Request('GET', uri)..followRedirects = false;
      final response = await _client.send(request);
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.stream.timeout(timeout)) {
        if ((response.contentLength ?? 0) > maxBytes ||
            bytes.length + chunk.length > maxBytes) {
          throw const FormatException('Public event feed exceeds size limit');
        }
        bytes.add(chunk);
      }
      return http.Response.bytes(bytes.takeBytes(), response.statusCode);
    });
  }

  Future<http.Response> post(
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    return _send(
      () => followRedirects
          ? _client.post(uri, headers: headers, body: body, encoding: encoding)
          : _sendWithoutRedirects(
              'POST',
              uri,
              headers: headers,
              body: body,
              encoding: encoding,
            ),
    );
  }

  Future<http.Response> _sendWithoutRedirects(
    String method,
    Uri uri, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) async {
    final request = http.Request(method, uri)..followRedirects = false;
    request.headers.addAll(headers ?? const {});
    if (encoding != null) request.encoding = encoding;
    if (body is String) request.body = body;
    if (body is List<int>) request.bodyBytes = body;
    if (body is Map<String, String>) request.bodyFields = body;
    return http.Response.fromStream(await _client.send(request));
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final attempts = maxAttempts < 1 ? 1 : maxAttempts;
    for (var attempt = 1; attempt <= attempts; attempt++) {
      try {
        final response = await request().timeout(timeout);
        final shouldRetry =
            response.statusCode >= 500 &&
            response.statusCode <= 599 &&
            attempt < attempts;
        if (!shouldRetry) return response;
      } on TimeoutException {
        if (attempt >= attempts) rethrow;
      } on http.ClientException {
        if (attempt >= attempts) rethrow;
      }

      if (retryDelay > Duration.zero) {
        await Future<void>.delayed(retryDelay);
      }
    }

    throw StateError('Event HTTP request exhausted all attempts.');
  }
}
