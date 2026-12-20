import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:pbl_app_joglo66/constants/api_endpoints.dart';
import 'package:pbl_app_joglo66/services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthServiceException implements Exception {
  final String message;

  const AuthServiceException(this.message);

  @override
  String toString() => message;
}

class AuthService extends ChangeNotifier {
  static const String _tokenKey = 'auth_token';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  AuthService({
    http.Client? httpClient,
    Duration requestTimeout = ApiClient.requestTimeout,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _requestTimeout = requestTimeout;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final Duration _requestTimeout;

  bool _isLoggedIn = false;
  String _role = 'guest';
  String? _token;
  int? _userId;

  bool get isLoggedIn => _isLoggedIn;
  String get role => _role;
  String? get token => _token;
  int? get userId => _userId;

  @override
  void dispose() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
    super.dispose();
  }

  Future<String?> _readSecureToken() async {
    try {
      return await _secureStorage.read(key: _tokenKey);
    } on Exception {
      throw const AuthServiceException(
        'Penyimpanan aman tidak tersedia. Periksa dukungan perangkat dan koneksi HTTPS.',
      );
    }
  }

  Future<void> _writeSecureToken(String token) async {
    try {
      await _secureStorage.write(key: _tokenKey, value: token);
    } on Exception {
      throw const AuthServiceException(
        'Token tidak dapat disimpan dengan aman. Sesi tidak dibuat.',
      );
    }
  }

  Future<void> _deleteSecureToken() async {
    try {
      await _secureStorage.delete(key: _tokenKey);
    } on Exception {
      throw const AuthServiceException(
        'Token tidak dapat dihapus dari penyimpanan aman.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const FormatException('Respons server bukan JSON yang valid.');
    }

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const FormatException('Format respons server tidak sesuai.');
  }

  String _responseMessage(Map<String, dynamic> data, String fallback) {
    final message = data['message'];
    return message is String && message.isNotEmpty ? message : fallback;
  }

  Future<void> checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    String? token = await _readSecureToken();
    final legacyToken = prefs.getString(_tokenKey);

    if (token == null || token.isEmpty) {
      if (legacyToken != null && legacyToken.isNotEmpty) {
        try {
          await _writeSecureToken(legacyToken);
        } on AuthServiceException {
          await prefs.remove(_tokenKey);
          rethrow;
        }
        await prefs.remove(_tokenKey);
        token = legacyToken;
      }
    } else if (legacyToken != null) {
      await prefs.remove(_tokenKey);
    }

    _token = token;
    _role = prefs.getString('user_role') ?? 'guest';
    _userId = prefs.getInt('user_id');
    _isLoggedIn = token != null && token.isNotEmpty;
    notifyListeners();
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final http.Response response;
    try {
      response = await _httpClient
          .post(
            Uri.parse(ApiEndpoints.login),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      return {
        'success': false,
        'message': 'Login melewati batas waktu 30 detik. Silakan coba lagi.',
      };
    } on http.ClientException {
      return {
        'success': false,
        'message':
            'Koneksi ke server gagal. Periksa jaringan dan konfigurasi CORS.',
      };
    }

    final Map<String, dynamic> data;
    try {
      data = _decodeResponse(response);
    } on FormatException {
      return {
        'success': false,
        'message': 'Respons server tidak dapat dibaca.',
      };
    }

    if (response.statusCode == 422) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final firstError = errors.values.first;
        if (firstError is List && firstError.isNotEmpty) {
          return {'success': false, 'message': firstError.first.toString()};
        }
      }
      return {
        'success': false,
        'message': _responseMessage(data, 'Validasi gagal.'),
      };
    }

    if (response.statusCode != 200) {
      final fallback = response.statusCode >= 500
          ? 'Server mengalami gangguan (HTTP ${response.statusCode}).'
          : 'Login ditolak (HTTP ${response.statusCode}).';
      return {
        'success': false,
        'message': _responseMessage(data, fallback),
      };
    }

    final user = data['user'];
    final token = data['token'];
    if (token is! String ||
        token.isEmpty ||
        user is! Map<String, dynamic> ||
        user['role'] is! String ||
        user['id'] is! int) {
      return {
        'success': false,
        'message': 'Respons login tidak memuat data sesi yang valid.',
      };
    }

    final role = user['role'] as String;
    final userId = user['id'] as int;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_role', role);
    await prefs.setInt('user_id', userId);

    try {
      await _writeSecureToken(token);
    } on AuthServiceException catch (error) {
      await prefs.remove('user_role');
      await prefs.remove('user_id');
      return {'success': false, 'message': error.message};
    }
    await prefs.remove(_tokenKey);

    _token = token;
    _role = role;
    _userId = userId;
    _isLoggedIn = true;
    notifyListeners();

    return {'success': true, 'message': 'Login berhasil'};
  }

  Future<Map<String, dynamic>> fetchProfile() async {
    final token = await _readSecureToken();
    if (token == null || token.isEmpty) {
      await clearLocalSession();
      throw const AuthServiceException(
        'Sesi telah habis. Silakan login kembali.',
      );
    }

    final http.Response response;
    try {
      response = await _httpClient
          .get(
            Uri.parse(ApiEndpoints.profile),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw const AuthServiceException(
        'Permintaan profil melewati batas waktu 30 detik.',
      );
    } on http.ClientException {
      throw const AuthServiceException(
        'Koneksi ke server gagal saat mengambil profil.',
      );
    }

    if (response.statusCode == 401) {
      await clearLocalSession();
      throw const AuthServiceException(
        'Sesi Anda telah berakhir. Silakan login kembali.',
      );
    }

    final Map<String, dynamic> data;
    try {
      data = _decodeResponse(response);
    } on FormatException {
      throw const AuthServiceException('Respons profil tidak dapat dibaca.');
    }

    if (response.statusCode == 200) {
      final profile = data['data'];
      if (profile is Map<String, dynamic>) {
        return profile;
      }
      throw const AuthServiceException('Data profil dari server tidak valid.');
    }

    throw AuthServiceException(
      _responseMessage(
        data,
        'Gagal mengambil profil (HTTP ${response.statusCode}).',
      ),
    );
  }

  Future<void> logout() async {
    final token = await _readSecureToken();
    if (token == null || token.isEmpty) {
      await clearLocalSession();
      return;
    }

    final http.Response response;
    try {
      response = await _httpClient
          .post(
            Uri.parse(ApiEndpoints.logout),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
          )
          .timeout(_requestTimeout);
    } on TimeoutException {
      throw const AuthServiceException(
        'Logout melewati batas waktu 30 detik. Sesi lokal tetap aktif.',
      );
    } on http.ClientException {
      throw const AuthServiceException(
        'Koneksi logout gagal. Sesi lokal tetap aktif.',
      );
    }

    if (response.statusCode == 401) {
      await clearLocalSession();
      return;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final Map<String, dynamic> data;
      try {
        data = _decodeResponse(response);
      } on FormatException {
        throw AuthServiceException(
          'Logout gagal (HTTP ${response.statusCode}). Sesi lokal tetap aktif.',
        );
      }
      throw AuthServiceException(
        '${_responseMessage(data, 'Logout gagal (HTTP ${response.statusCode}).')} '
        'Sesi lokal tetap aktif.',
      );
    }

    await clearLocalSession();
  }

  Future<void> clearLocalSession() async {
    _isLoggedIn = false;
    _role = 'guest';
    _token = null;
    _userId = null;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove('user_role');
    await prefs.remove('user_id');
    await _deleteSecureToken();
  }
}
