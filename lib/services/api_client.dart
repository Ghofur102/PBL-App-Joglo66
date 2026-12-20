import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiClient {
  static const Duration requestTimeout = Duration(seconds: 30);
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  static Future<void> Function()? onUnauthorized;

  static Future<Map<String, String>> getHeaders(
    Map<String, String>? customHeaders, {
    bool includeJsonContentType = true,
  }) async {
    final token = await _secureStorage.read(key: 'auth_token') ?? '';

    final headers = <String, String>{
      'Accept': 'application/json',
      if (includeJsonContentType) 'Content-Type': 'application/json',
    };

    if (token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    if (customHeaders != null) {
      headers.addAll(customHeaders);
    }

    return headers;
  }

  static Future<http.Response> get(Uri url, {Map<String, String>? headers}) async {
    final mergedHeaders = await getHeaders(headers);
    final response = await http.get(url, headers: mergedHeaders).timeout(requestTimeout);
    await _interceptUnauthorized(response.statusCode);
    return response;
  }

  static Future<http.Response> post(Uri url, {Map<String, String>? headers, Object? body}) async {
    final mergedHeaders = await getHeaders(headers);
    final response = await http.post(url, headers: mergedHeaders, body: body).timeout(requestTimeout);
    await _interceptUnauthorized(response.statusCode);
    return response;
  }

  static Future<http.Response> sendMultipart(http.MultipartRequest request) async {
    final mergedHeaders = await getHeaders(
      request.headers,
      includeJsonContentType: false,
    );
    request.headers.addAll(mergedHeaders);

    final streamedResponse = await request.send().timeout(requestTimeout);
    final response = await http.Response.fromStream(streamedResponse);
    await _interceptUnauthorized(response.statusCode);
    return response;
  }

  static Future<void> _interceptUnauthorized(int statusCode) async {
    if (statusCode == 401) {
      await onUnauthorized?.call();
      throw const FormatException('Sesi Anda telah habis (401). Silakan login kembali.');
    }
  }
}
