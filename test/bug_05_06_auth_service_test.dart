import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pbl_app_joglo66/services/api_client.dart';
import 'package:pbl_app_joglo66/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AuthService authService;
  late MockClient client;

  void configureClient(
    Future<http.Response> Function(http.Request request) handler, {
    Duration requestTimeout = const Duration(seconds: 30),
  }) {
    client = MockClient(handler);
    authService = AuthService(
      httpClient: client,
      requestTimeout: requestTimeout,
    );
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    configureClient((_) async => http.Response('{}', 404));
  });

  tearDown(() {
    authService.dispose();
    client.close();
  });

  group('BUG-05 secure token storage', () {
    test('API client reads the bearer token from secure storage', () async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_token': 'test-token',
      });

      final headers = await ApiClient.getHeaders(null);

      expect(headers['Authorization'], 'Bearer test-token');
      expect(headers['Accept'], 'application/json');
    });

    test('login stores the token securely and keeps only profile metadata in preferences', () async {
      configureClient((request) async {
        expect(request.method, 'POST');
        expect(jsonDecode(request.body), {
          'email': 'admin@example.test',
          'password': 'test-password',
        });
        return http.Response(
          jsonEncode({
            'token': 'test-token',
            'user': {'role': 'admin', 'id': 42},
          }),
          200,
        );
      });

      final result = await authService.login(
        'admin@example.test',
        'test-password',
      );
      final secureToken = await const FlutterSecureStorage().read(
        key: 'auth_token',
      );
      final prefs = await SharedPreferences.getInstance();

      expect(result['success'], isTrue);
      expect(secureToken, 'test-token');
      expect(prefs.getString('auth_token'), isNull);
      expect(prefs.getString('user_role'), 'admin');
      expect(prefs.getInt('user_id'), 42);
    });

    test('startup migrates a legacy token and removes it from preferences', () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({
        'auth_token': 'legacy-test-token',
        'user_role': 'owner',
        'user_id': 9,
      });

      await authService.checkLoginStatus();

      final secureToken = await const FlutterSecureStorage().read(
        key: 'auth_token',
      );
      final prefs = await SharedPreferences.getInstance();

      expect(authService.isLoggedIn, isTrue);
      expect(authService.role, 'owner');
      expect(secureToken, 'legacy-test-token');
      expect(prefs.getString('auth_token'), isNull);
    });
  });

  group('BUG-06 auth request handling', () {
    test('login timeout returns a timeout-specific failure', () async {
      final pendingResponse = Completer<http.Response>();
      configureClient(
        (_) => pendingResponse.future,
        requestTimeout: const Duration(milliseconds: 1),
      );

      final result = await authService.login('admin@example.test', 'password');
      pendingResponse.complete(http.Response('{}', 200));

      expect(result['success'], isFalse);
      expect(result['message'], contains('batas waktu'));
    });

    test('login reports an HTTP server error separately from a connection error', () async {
      configureClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Server unavailable'}),
          503,
        ),
      );

      final result = await authService.login('admin@example.test', 'password');

      expect(result['success'], isFalse);
      expect(result['message'], 'Server unavailable');
    });

    test('login reports connection failures separately from HTTP errors', () async {
      configureClient(
        (_) => Future<http.Response>.error(
          http.ClientException('network unavailable'),
        ),
      );

      final result = await authService.login('admin@example.test', 'password');

      expect(result['success'], isFalse);
      expect(result['message'], contains('Koneksi ke server gagal'));
    });

    test('login reports validation errors from HTTP 422', () async {
      configureClient(
        (_) async => http.Response(
          jsonEncode({
            'message': 'The given data was invalid.',
            'errors': {
              'email': ['Email atau password tidak sesuai.'],
            },
          }),
          422,
        ),
      );

      final result = await authService.login('admin@example.test', 'wrong');

      expect(result['success'], isFalse);
      expect(result['message'], 'Email atau password tidak sesuai.');
    });

    test('login reports unauthorized HTTP 401 responses', () async {
      configureClient(
        (_) async => http.Response(
          jsonEncode({'message': 'Kredensial tidak valid.'}),
          401,
        ),
      );

      final result = await authService.login('admin@example.test', 'wrong');

      expect(result['success'], isFalse);
      expect(result['message'], 'Kredensial tidak valid.');
    });

    test('logout timeout retains the local session', () async {
      final pendingResponse = Completer<http.Response>();
      FlutterSecureStorage.setMockInitialValues({
        'auth_token': 'test-token',
      });
      SharedPreferences.setMockInitialValues({
        'user_role': 'admin',
        'user_id': 42,
      });
      configureClient(
        (_) => pendingResponse.future,
        requestTimeout: const Duration(milliseconds: 1),
      );
      await authService.checkLoginStatus();

      await expectLater(
        authService.logout(),
        throwsA(isA<AuthServiceException>()),
      );
      pendingResponse.complete(http.Response('{}', 204));

      expect(authService.isLoggedIn, isTrue);
      expect(
        await const FlutterSecureStorage().read(key: 'auth_token'),
        'test-token',
      );
    });

    test('logout HTTP failure retains the local session', () async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_token': 'test-token',
      });
      SharedPreferences.setMockInitialValues({
        'user_role': 'admin',
        'user_id': 42,
      });
      configureClient((_) async => http.Response('{}', 500));
      await authService.checkLoginStatus();

      await expectLater(
        authService.logout(),
        throwsA(isA<AuthServiceException>()),
      );

      expect(authService.isLoggedIn, isTrue);
      expect(
        await const FlutterSecureStorage().read(key: 'auth_token'),
        'test-token',
      );
    });

    test('logout HTTP 401 clears the local secure session', () async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_token': 'expired-test-token',
      });
      SharedPreferences.setMockInitialValues({
        'user_role': 'admin',
        'user_id': 42,
      });
      configureClient((_) async => http.Response('{}', 401));
      await authService.checkLoginStatus();

      await authService.logout();

      final prefs = await SharedPreferences.getInstance();
      expect(authService.isLoggedIn, isFalse);
      expect(
        await const FlutterSecureStorage().read(key: 'auth_token'),
        isNull,
      );
      expect(prefs.getString('user_role'), isNull);
      expect(prefs.getInt('user_id'), isNull);
    });
  });
}
