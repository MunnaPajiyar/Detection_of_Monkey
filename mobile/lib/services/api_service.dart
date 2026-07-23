import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../models/api_response.dart';
import 'secure_storage_service.dart';

/// Central HTTP client: injects the JWT access token, transparently retries
/// once on a 401 using the refresh token, and normalizes every response into
/// [ApiResponse] / throws [ApiException] on failure.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  String baseUrl = ApiConstants.defaultBaseUrl;
  final http.Client _client = http.Client();
  static const Duration _timeout = Duration(seconds: 15);

  void setBaseUrl(String url) {
    baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final cleanQuery = query?.map((k, v) => MapEntry(k, v.toString()));
    return Uri.parse('$baseUrl$path').replace(queryParameters: cleanQuery);
  }

  Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final headers = {'Content-Type': 'application/json', 'Accept': 'application/json'};
    if (withAuth) {
      final token = await SecureStorageService.instance.getAccessToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<T> get<T>(String path, T Function(dynamic) parser, {Map<String, dynamic>? query, bool withAuth = true}) {
    return _send('GET', path, parser, query: query, withAuth: withAuth);
  }

  Future<T> post<T>(String path, T Function(dynamic) parser, {Map<String, dynamic>? body, bool withAuth = true}) {
    return _send('POST', path, parser, body: body, withAuth: withAuth);
  }

  Future<T> patch<T>(String path, T Function(dynamic) parser, {Map<String, dynamic>? body, bool withAuth = true}) {
    return _send('PATCH', path, parser, body: body, withAuth: withAuth);
  }

  Future<T> put<T>(String path, T Function(dynamic) parser, {Map<String, dynamic>? body, bool withAuth = true}) {
    return _send('PUT', path, parser, body: body, withAuth: withAuth);
  }

  Future<T> delete<T>(String path, T Function(dynamic) parser, {bool withAuth = true}) {
    return _send('DELETE', path, parser, withAuth: withAuth);
  }

  Future<T> _send<T>(
    String method,
    String path,
    T Function(dynamic) parser, {
    Map<String, dynamic>? query,
    Map<String, dynamic>? body,
    bool withAuth = true,
    bool isRetry = false,
  }) async {
    late http.Response response;
    try {
      final uri = _uri(path, query);
      final headers = await _headers(withAuth: withAuth);
      final encodedBody = body != null ? jsonEncode(body) : null;

      switch (method) {
        case 'GET':
          response = await _client.get(uri, headers: headers).timeout(_timeout);
          break;
        case 'POST':
          response = await _client.post(uri, headers: headers, body: encodedBody).timeout(_timeout);
          break;
        case 'PATCH':
          response = await _client.patch(uri, headers: headers, body: encodedBody).timeout(_timeout);
          break;
        case 'PUT':
          response = await _client.put(uri, headers: headers, body: encodedBody).timeout(_timeout);
          break;
        case 'DELETE':
          response = await _client.delete(uri, headers: headers).timeout(_timeout);
          break;
        default:
          throw ApiException('Unsupported method $method');
      }
    } on TimeoutException {
      throw ApiException('The server did not respond in time. Check the Raspberry Pi / server IP in Settings.');
    } catch (e) {
      throw ApiException('Could not reach the server. Check your network and server IP.');
    }

    Map<String, dynamic> json;
    try {
      json = response.body.isEmpty ? {} : jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Received an invalid response from the server (HTTP ${response.statusCode})');
    }

    if (response.statusCode == 401 && withAuth && !isRetry) {
      final refreshed = await _tryRefreshToken();
      if (refreshed) {
        return _send(method, path, parser, query: query, body: body, withAuth: withAuth, isRetry: true);
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final parsed = ApiResponse<T>.fromJson(json, parser);
      return parsed.data as T;
    }

    throw ApiException(
      json['message'] as String? ?? 'Request failed (HTTP ${response.statusCode})',
      statusCode: response.statusCode,
      errors: json['errors'] as Map<String, dynamic>?,
    );
  }

  Future<bool> _tryRefreshToken() async {
    final refreshToken = await SecureStorageService.instance.getRefreshToken();
    if (refreshToken == null) return false;
    try {
      final response = await _client.post(
        _uri(ApiConstants.refresh),
        headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $refreshToken'},
      ).timeout(_timeout);
      if (response.statusCode != 200) return false;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final newAccessToken = (json['data'] as Map<String, dynamic>?)?['access_token'] as String?;
      if (newAccessToken == null) return false;
      await SecureStorageService.instance.saveAccessToken(newAccessToken);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Downloads raw bytes from an absolute or relative URL (used for detection
  /// images, which already come from the API with a cache-busting query param).
  Future<List<int>> downloadBytes(String url) async {
    final uri = url.startsWith('http') ? Uri.parse(url) : _uri(url);
    final response = await _client.get(uri).timeout(_timeout);
    if (response.statusCode != 200) {
      throw ApiException('Failed to download image (HTTP ${response.statusCode})');
    }
    return response.bodyBytes;
  }
}
