// AgriVision NTB - API Client
// Satu pintu untuk semua permintaan ke backend AgriVision.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Why a request failed, so that a screen can explain it correctly.
enum ApiFailure {
  /// The app was built without a server address.
  notConfigured,

  /// The server cannot be reached: no signal, timeout, or server down.
  unreachable,

  /// The server refused the data (HTTP 4xx).
  rejected,

  /// The API key was refused (HTTP 401 or 403 from Groq).
  invalidKey,

  /// Too many requests (HTTP 429).
  rateLimited,

  /// The server or a service behind it failed (HTTP 5xx or a broken answer).
  serviceError,
}

class ApiException implements Exception {
  final ApiFailure failure;
  final int? statusCode;

  const ApiException(this.failure, {this.statusCode});

  @override
  String toString() => 'ApiException(${failure.name}, status: $statusCode)';
}

class ApiClient {
  ApiClient({http.Client? httpClient, String? baseUrl})
    : _http = httpClient ?? http.Client(),
      _baseUrl = (baseUrl ?? AppConfig.apiBaseUrl).replaceAll(
        RegExp(r'/+$'),
        '',
      );

  final http.Client _http;
  final String _baseUrl;

  static const Duration defaultTimeout = Duration(seconds: 20);

  /// Long enough for a small server that has to wake up first.
  static const Duration aiTimeout = Duration(seconds: 90);

  bool get isConfigured => _baseUrl.isNotEmpty;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) => _send(defaultTimeout, () {
    return _http.get(_uri(path).replace(queryParameters: query));
  });

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = defaultTimeout,
  }) => _send(timeout, () {
    return _http.post(
      _uri(path),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(body),
    );
  });

  Future<Map<String, dynamic>> postImage(
    String path,
    List<int> bytes, {
    Map<String, String> fields = const {},
    Duration timeout = aiTimeout,
  }) => _send(timeout, () async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: 'leaf.jpg'),
      );
    return http.Response.fromStream(await _http.send(request));
  });

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Future<Map<String, dynamic>> _send(
    Duration timeout,
    Future<http.Response> Function() request,
  ) async {
    if (!isConfigured) throw const ApiException(ApiFailure.notConfigured);

    final http.Response response;
    try {
      response = await request().timeout(timeout);
    } on TimeoutException {
      throw const ApiException(ApiFailure.unreachable);
    } on SocketException {
      throw const ApiException(ApiFailure.unreachable);
    } on http.ClientException {
      throw const ApiException(ApiFailure.unreachable);
    }

    final code = response.statusCode;
    if (code == 429) {
      throw ApiException(ApiFailure.rateLimited, statusCode: code);
    }
    if (code >= 400 && code < 500) {
      throw ApiException(ApiFailure.rejected, statusCode: code);
    }
    if (code < 200 || code >= 300) {
      throw ApiException(ApiFailure.serviceError, statusCode: code);
    }

    try {
      return json.decode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on Object {
      throw ApiException(ApiFailure.serviceError, statusCode: code);
    }
  }
}
