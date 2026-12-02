import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/app_config.dart';
import 'app_failure.dart';

class ApiClient {
  final http.Client _client;
  String? _token;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  void setToken(String? token) {
    _token = token;
  }

  void clearToken() {
    _token = null;
  }

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<dynamic> _handleResponse(http.Response response) async {
    final correlationId = response.headers['x-correlation-id'];

    dynamic body;
    if (response.body.isNotEmpty) {
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = response.body;
      }
    } else {
      body = {};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final errorObj = body is Map
        ? body['error'] as Map<String, dynamic>?
        : null;
    final message =
        errorObj?['message'] as String? ?? 'An unexpected error occurred.';
    final code = errorObj?['code'] as String? ?? 'UNKNOWN_ERROR';

    switch (response.statusCode) {
      case 400:
      case 422:
        final fields = errorObj?['fields'] as Map<String, dynamic>?;
        final parsedFields =
            fields?.map((k, v) => MapEntry(k, List<String>.from(v as List))) ??
            {};
        throw ValidationFailure(
          message,
          parsedFields,
          correlationId: correlationId,
        );
      case 401:
        throw UnauthorizedFailure(message, correlationId: correlationId);
      case 403:
        throw ForbiddenFailure(message, correlationId: correlationId);
      case 404:
        throw NotFoundFailure(message, correlationId: correlationId);
      case 409:
        throw ConflictFailure(message, correlationId: correlationId);
      case 423:
        throw LockedFailure(message, correlationId: correlationId);
      case 429:
        throw RateLimitedFailure(message, correlationId: correlationId);
      case 500:
      case 503:
        throw ServerFailure(message, correlationId: correlationId);
      default:
        throw ServerFailure(
          'Unknown error: $code',
          correlationId: correlationId,
        );
    }
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return await _handleResponse(response);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw NetworkFailure(
        'Failed to connect to the server. Please check your internet connection.',
      );
    }
  }

  Future<dynamic> get(String path, {Map<String, String>? queryParams}) async {
    try {
      // Cache-busting: Append a timestamp to prevent browser caching (304 Not Modified)
      final mergedParams = {
        ...?queryParams,
        '_t': DateTime.now().millisecondsSinceEpoch.toString(),
      };

      var uri = Uri.parse('${AppConfig.apiBaseUrl}$path');
      uri = uri.replace(queryParameters: mergedParams);

      final response = await _client.get(uri, headers: _headers);
      return await _handleResponse(response);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw NetworkFailure(
        'Failed to connect to the server. Please check your internet connection.',
      );
    }
  }

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) async {
    try {
      final response = await _client.patch(
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      );
      return await _handleResponse(response);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw NetworkFailure(
        'Failed to connect to the server. Please check your internet connection.',
      );
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final response = await _client.delete(
        Uri.parse('${AppConfig.apiBaseUrl}$path'),
        headers: _headers,
      );
      return await _handleResponse(response);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw NetworkFailure(
        'Failed to connect to the server. Please check your internet connection.',
      );
    }
  }
}
