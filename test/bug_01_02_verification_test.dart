import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:pbl_app_joglo66/router/app_router.dart';
import 'package:pbl_app_joglo66/router/protected_route.dart';
import 'package:pbl_app_joglo66/services/api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CapturedRequest {
  final String method;
  final Uri url;
  final Map<String, List<String>> headers = {};

  _CapturedRequest(this.method, this.url);
}

class _FakeHttpHeaders implements HttpHeaders {
  final Map<String, List<String>> _map;
  _FakeHttpHeaders(this._map);

  @override
  List<String>? operator [](String name) => _map[name.toLowerCase()];

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    final key = preserveHeaderCase ? name : name.toLowerCase();
    _map.putIfAbsent(key, () => []).add(value.toString());
  }

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    final key = preserveHeaderCase ? name : name.toLowerCase();
    _map[key] = [value.toString()];
  }

  @override
  void removeAll(String name) => _map.remove(name.toLowerCase());

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _map.forEach(action);
  }

  @override
  String? value(String name) => _map[name.toLowerCase()]?.firstOrNull;

  @override
  ContentType? contentType;

  @override
  int contentLength = -1;

  @override
  bool chunkedTransferEncoding = false;

  @override
  bool persistentConnection = true;

  @override
  DateTime? date;

  @override
  DateTime? expires;

  @override
  String? host;

  @override
  DateTime? ifModifiedSince;

  @override
  int? port;

  @override
  void clear() => _map.clear();

  @override
  void noFolding(String name) {}

  @override
  void remove(String name, Object value) {
    _map[name.toLowerCase()]?.remove(value.toString());
  }
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final List<int> _bodyBytes = utf8.encode('{"status":"ok"}');

  @override
  int get statusCode => 200;

  @override
  String get reasonPhrase => 'OK';

  @override
  int get contentLength => _bodyBytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  bool get persistentConnection => false;

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  X509Certificate? get certificate => null;

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  List<Cookie> get cookies => const [];

  @override
  HttpHeaders get headers => _FakeHttpHeaders({});

  @override
  Future<Socket> detachSocket() =>
      Future.error(UnsupportedError('detachSocket not supported'));

  @override
  Future<HttpClientResponse> redirect([
    String? method,
    Uri? url,
    bool? followLoops,
  ]) => Future.error(UnsupportedError('redirect not supported'));

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bodyBytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class _FakeHttpClientRequest implements HttpClientRequest {
  final _CapturedRequest captured;
  late final _FakeHttpHeaders _headers = _FakeHttpHeaders(captured.headers);

  _FakeHttpClientRequest(this.captured);

  @override
  HttpHeaders get headers => _headers;

  @override
  Encoding encoding = utf8;

  @override
  bool bufferOutput = true;

  @override
  int contentLength = -1;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  bool persistentConnection = true;

  @override
  String get method => captured.method;

  @override
  Uri get uri => captured.url;

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  List<Cookie> get cookies => [];

  @override
  Future<HttpClientResponse> get done async => _FakeHttpClientResponse();

  @override
  Future<HttpClientResponse> close() async {
    if (_headers.contentType != null &&
        !captured.headers.containsKey('content-type')) {
      captured.headers['content-type'] = [_headers.contentType.toString()];
    }
    return _FakeHttpClientResponse();
  }

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  void add(List<int> data) {}

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await stream.drain<void>();
  }

  @override
  Future<void> flush() async {}

  @override
  void write(Object? object) {}

  @override
  void writeAll(Iterable objects, [String separator = '']) {}

  @override
  void writeCharCode(int charCode) {}

  @override
  void writeln([Object? object = '']) {}
}

class _FakeHttpClient implements HttpClient {
  final List<_CapturedRequest> requests = [];

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final captured = _CapturedRequest(method, url);
    requests.add(captured);
    return _FakeHttpClientRequest(captured);
  }

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<String>? _headerValues(Map<String, List<String>> headers, String name) {
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == name.toLowerCase()) {
      return entry.value;
    }
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BUG-01 Verification: Role admin authorization in app_router', () {
    testWidgets('admin role can access admin ProtectedRoute without denial', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: ProtectedRoute(
            allowedRoles: ['admin', 'worker'],
            currentRole: 'admin',
            child: Scaffold(body: Text('Dashboard Admin')),
          ),
        ),
      );

      expect(find.text('Dashboard Admin'), findsOneWidget);
      expect(find.text('Akses Ditolak'), findsNothing);
      expect(find.text('Batasan Hak Akses'), findsNothing);
    });

    testWidgets(
      'regression: worker allowed, owner & treasurer remain isolated on admin route',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: ProtectedRoute(
              allowedRoles: ['admin', 'worker'],
              currentRole: 'worker',
              child: Scaffold(body: Text('Dashboard Admin')),
            ),
          ),
        );
        expect(find.text('Dashboard Admin'), findsOneWidget);

        for (final restrictedRole in ['owner', 'treasurer']) {
          await tester.pumpWidget(
            MaterialApp(
              home: ProtectedRoute(
                allowedRoles: const ['admin', 'worker'],
                currentRole: restrictedRole,
                child: const Scaffold(body: Text('Dashboard Admin')),
              ),
            ),
          );
          expect(find.text('Akses Ditolak'), findsOneWidget);
          expect(find.text('Dashboard Admin'), findsNothing);
        }
      },
    );

    test('appRouter registers admin routes with admin role access', () async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_token': 'dummy-token',
      });
      SharedPreferences.setMockInitialValues({
        'user_role': 'admin',
        'user_id': 1,
      });
      await authService.checkLoginStatus();

      final shellRoute = appRouter.configuration.routes.whereType<ShellRoute>().first;
      final adminDashboardRoute = shellRoute.routes
          .whereType<GoRoute>()
          .firstWhere((r) => r.path == '/admin/dashboard');

      expect(adminDashboardRoute.path, '/admin/dashboard');
      expect(authService.role, 'admin');
    });
  });

  group('BUG-02 Verification: ApiClient.sendMultipart Content-Type header', () {
    test(
      'sendMultipart preserves multipart/form-data Content-Type and does not set application/json',
      () async {
        FlutterSecureStorage.setMockInitialValues({'auth_token': 'token-abc'});
        SharedPreferences.setMockInitialValues({});
        final fakeClient = _FakeHttpClient();

        await HttpOverrides.runZoned(() async {
          final request = http.MultipartRequest(
            'POST',
            Uri.parse('https://example.test/api/upload'),
          );
          request.fields['description'] = 'Bukti pengeluaran';
          request.files.add(
            http.MultipartFile.fromBytes(
              'photo',
              utf8.encode('fake-image-bytes'),
              filename: 'bukti.jpg',
            ),
          );

          final response = await ApiClient.sendMultipart(request);
          expect(response.statusCode, 200);
        }, createHttpClient: (_) => fakeClient);

        expect(fakeClient.requests, hasLength(1));
        final sent = fakeClient.requests.single;
        final contentType =
            _headerValues(sent.headers, 'content-type')?.join('; ') ?? '';
        expect(contentType, startsWith('multipart/form-data; boundary='));
        expect(contentType, isNot(contains('application/json')));
        expect(_headerValues(sent.headers, 'accept'), ['application/json']);
        expect(
          _headerValues(sent.headers, 'authorization'),
          ['Bearer token-abc'],
        );
      },
    );

    test(
      'regression: ApiClient.get and ApiClient.post still send application/json',
      () async {
        FlutterSecureStorage.setMockInitialValues({'auth_token': 'token-abc'});
        SharedPreferences.setMockInitialValues({});
        final fakeClient = _FakeHttpClient();

        await HttpOverrides.runZoned(() async {
          final getRes = await ApiClient.get(
            Uri.parse('https://example.test/api/items'),
          );
          final postRes = await ApiClient.post(
            Uri.parse('https://example.test/api/items'),
            body: jsonEncode({'name': 'Lapangan A'}),
          );
          expect(getRes.statusCode, 200);
          expect(postRes.statusCode, 200);
        }, createHttpClient: (_) => fakeClient);

        expect(fakeClient.requests, hasLength(2));
        for (final req in fakeClient.requests) {
          final contentType =
              _headerValues(req.headers, 'content-type')?.join('; ') ?? '';
          expect(contentType, contains('application/json'));
          expect(_headerValues(req.headers, 'accept'), ['application/json']);
          expect(
            _headerValues(req.headers, 'authorization'),
            ['Bearer token-abc'],
          );
        }
      },
    );
  });
}
