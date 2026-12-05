import 'dart:convert';
import 'dart:developer' as developer;

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

const String _logName = 'ApiClient';
const _sensitiveKeys = {'pin', 'password', 'token', 'accessToken', 'access_token', 'jwt'};

class ApiClient {
  ApiClient(this._tokenStorage);

  final TokenStorage _tokenStorage;

  Future<String?> getToken() => _tokenStorage.getToken();

  Future<dynamic> get(String path, {Map<String, String>? queryParameters}) {
    return _request('GET', path, queryParameters: queryParameters);
  }

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) {
    return _request('POST', path, body: body);
  }

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) {
    return _request('PATCH', path, body: body);
  }

  Future<dynamic> put(String path, {Map<String, dynamic>? body}) {
    return _request('PUT', path, body: body);
  }

  Future<dynamic> delete(String path) {
    return _request('DELETE', path);
  }

  Future<dynamic> _request(String method, String path, {Map<String, dynamic>? body, Map<String, String>? queryParameters}) async {
    final uri = _buildUri(path, queryParameters: queryParameters);
    final headers = await _buildHeaders(method);
    final encodedBody = body == null ? null : jsonEncode(body);

    _logRequest(method, uri, body, headers);

    late http.Response response;

    try {
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers);
        case 'POST':
          response = await http.post(uri, headers: headers, body: encodedBody);
        case 'PATCH':
          response = await http.patch(uri, headers: headers, body: encodedBody);
        case 'PUT':
          response = await http.put(uri, headers: headers, body: encodedBody);
        case 'DELETE':
          response = await http.delete(uri, headers: headers);
        default:
          throw ApiException('Unsupported HTTP method: $method');
      }
    } catch (error, stackTrace) {
      developer.log('API network error [$method $uri]: $error', name: _logName, error: error, stackTrace: stackTrace);
      rethrow;
    }

    return _handleResponse(method, uri, response);
  }

  Uri _buildUri(String path, {Map<String, String>? queryParameters}) {
    final uri = buildApiUri(path);
    if (!uri.hasScheme || uri.host.isEmpty) {
      throw ApiException('Invalid API URL for path: $path');
    }
    return queryParameters == null ? uri : uri.replace(queryParameters: queryParameters);
  }

  Future<Map<String, String>> _buildHeaders(String method) async {
    final headers = <String, String>{'Accept': 'application/json'};

    if (method != 'GET' && method != 'DELETE') {
      headers['Content-Type'] = 'application/json';
    }

    final token = await _tokenStorage.getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    } 

    return headers;
  }

  dynamic _handleResponse(String method, Uri uri, http.Response response) {
    dynamic decodedBody;

    if (response.body.isNotEmpty) {
      try {
        decodedBody = jsonDecode(response.body);
      } catch (_) {
        decodedBody = response.body;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      _logSuccess(method, uri, response.statusCode, decodedBody);
      return decodedBody;
    }

    final errorMessage = _extractErrorMessage(decodedBody, response.reasonPhrase);
    _logFailure(method, uri, response.statusCode, decodedBody, errorMessage);

    final errorData = decodedBody is Map ? Map<String, dynamic>.from(decodedBody) : null;
    final errorCode = errorData?['code'];

    throw ApiException(
      errorMessage,
      statusCode: response.statusCode,
      code: errorCode is String ? errorCode : null,
      data: errorData,
    );
  }

  void _logRequest(String method, Uri uri, Map<String, dynamic>? body, Map<String, String> headers) {
    final hasToken = headers.containsKey('Authorization');
    final payload = body == null ? '' : '\nRequest body:\n${_formatForLog(_redactSensitive(body))}';
    developer.log(
      'API request → $method $uri (auth: $hasToken)$payload',
      name: _logName,
    );
  }

  void _logSuccess(String method, Uri uri, int statusCode, dynamic body) {
    developer.log(
      'API success ← $method $uri [$statusCode]\nResponse body:\n${_formatForLog(_redactSensitive(body))}',
      name: _logName,
    );
  }

  void _logFailure(String method, Uri uri, int statusCode, dynamic body, String message) {
    developer.log(
      'API failed ← $method $uri [$statusCode] $message\nResponse body:\n${_formatForLog(_redactSensitive(body))}',
      name: _logName,
      level: 900,
    );
  }

  String _formatForLog(dynamic value) {
    if (value == null) {
      return '(empty)';
    }

    try {
      return const JsonEncoder.withIndent('  ').convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  dynamic _redactSensitive(dynamic value) {
    if (value is Map) {
      return value.map((key, item) {
        final keyText = key.toString().toLowerCase();
        if (_sensitiveKeys.contains(keyText)) {
          return MapEntry(key, '***');
        }
        return MapEntry(key, _redactSensitive(item));
      });
    }

    if (value is List) {
      return value.map(_redactSensitive).toList();
    }

    return value;
  }

  String _extractErrorMessage(dynamic decodedBody, String? reasonPhrase) {
    if (decodedBody is Map<String, dynamic>) {
      final message = decodedBody['message'] ?? decodedBody['error'] ?? decodedBody['detail'];
      if (message != null) {
        return message.toString();
      }

      final nested = decodedBody['data'];
      if (nested is Map<String, dynamic>) {
        final nestedMessage = nested['message'] ?? nested['error'];
        if (nestedMessage != null) {
          return nestedMessage.toString();
        }
      }
    }

    if (decodedBody is String && decodedBody.contains('<!DOCTYPE html>')) {
      final match = RegExp(r'<pre>(.*?)</pre>', dotAll: true).firstMatch(decodedBody);
      if (match != null) {
        return 'API route not found: ${match.group(1)?.trim()}';
      }
      return 'API route not found. Check base URL and endpoint path.';
    }

    return reasonPhrase ?? 'Request failed';
  }
}
