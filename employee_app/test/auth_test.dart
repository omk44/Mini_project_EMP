import 'dart:convert';

import 'package:employee_app/features/auth/business/providers/auth_provider.dart';
import 'package:employee_app/features/auth/data/repositories/remote_auth_repository.dart';

import 'package:employee_app/features/auth/data/repositories/auth_repository.dart';
import 'package:employee_app/features/auth/business/services/auth_service.dart';
import 'package:employee_app/core/network/api_client.dart';
import 'package:employee_app/core/storage/token_storage.dart';
import 'package:employee_app/features/auth/data/models/auth_response.dart';
import 'package:employee_app/features/auth/data/services/auth_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('refresh sessions', () {
    late _MemoryTokenStorage store;
    late AuthProvider provider;
    late ApiClient api;
    late Future<http.Response> Function(http.Request) respond;
    AuthResponse pair(String key, {bool expired = false}) => AuthResponse(
      user: _session().user,
      accessToken: key,
      expiresAtUtc: DateTime.now().toUtc().add(
        Duration(minutes: expired ? -1 : 30),
      ),
      refreshToken: 'refresh-$key',
      refreshTokenExpiresAtUtc: DateTime.now().toUtc().add(
        const Duration(days: 7),
      ),
    );

    setUp(() {
      store = _MemoryTokenStorage(pair('first'));
      api = ApiClient(
        client: MockClient((request) => respond(request)),
        accessTokenProvider: store.readAccessToken,
        refreshAccessToken: (token) => provider.refreshAccessToken(token),
      );
      final repository = RemoteAuthRepository(AuthApiService(api));
      provider = AuthProvider(AuthService(repository, store));
      addTearDown(api.close);
      addTearDown(provider.dispose);
    });

    test(
      'parallel 401s share one refresh and replay the same POST bodies',
      () async {
        var refreshes = 0;
        var retries = 0;
        respond = (request) async {
          if (request.url.path.endsWith('/auth/refresh')) {
            refreshes++;
            expect(request.headers['authorization'], isNull);
            expect(jsonDecode(request.body)['refreshToken'], 'refresh-first');
            await Future<void>.delayed(Duration.zero);
            return http.Response(jsonEncode(pair('second').toJson()), 200);
          }
          expect(request.body, '{"id":42}');
          if (request.headers['authorization'] == 'Bearer first') {
            return http.Response('', 401);
          }
          retries++;
          expect(request.headers['authorization'], 'Bearer second');
          return http.Response('', 201);
        };
        await provider.restoreSession();
        await Future.wait([
          for (var i = 0; i < 2; i++) api.postJson('employees', '{"id":42}'),
        ]);
        expect(refreshes, 1);
        expect(retries, 2);
        expect(store.session?.refreshToken, 'refresh-second');
        expect(provider.session?.accessToken, 'second');
      },
    );

    test('rejected refresh clears the session without recursion', () async {
      var calls = 0;
      respond = (request) async {
        calls++;
        return http.Response('', 401);
      };
      await provider.restoreSession();
      expect((await api.get('employees')).statusCode, 401);
      expect(calls, 2);
      expect(provider.session, isNull);
      expect(store.session, isNull);
    });

    test(
      'offline restart preserves session and reconnect renews before logout',
      () async {
        store.session = pair('first', expired: true);
        respond = (request) async => throw http.ClientException('Offline');
        await provider.restoreSession();
        expect(provider.session?.accessToken, 'first');
        expect(store.session?.refreshToken, 'refresh-first');
        var revoked = false;
        respond = (request) async {
          if (request.url.path.endsWith('/auth/refresh')) {
            return http.Response(jsonEncode(pair('second').toJson()), 200);
          }
          if (request.url.path.endsWith('/auth/logout')) {
            expect(jsonDecode(request.body)['refreshToken'], 'refresh-second');
            revoked = true;
            return http.Response('', 204);
          }
          return http.Response(
            '',
            request.headers['authorization'] == 'Bearer second' ? 200 : 401,
          );
        };
        expect((await api.get('employees')).statusCode, 200);
        await provider.logout();
        expect(revoked, isTrue);
        expect(store.session, isNull);
      },
    );

    test(
      'expired access token renews on startup, forbidden responses never retry',
      () async {
        store.session = pair('first', expired: true);
        var calls = 0;
        respond = (request) async {
          calls++;
          return request.url.path.endsWith('/auth/refresh')
              ? http.Response(jsonEncode(pair('second').toJson()), 200)
              : http.Response('', 403);
        };
        await provider.restoreSession();
        expect(provider.session?.accessToken, 'second');
        expect((await api.get('employees')).statusCode, 403);
        expect(calls, 2);
      },
    );
  });

  test(
    'rejected login shows a credential error and skips session logout',
    () async {
      final storage = _MemoryTokenStorage(_session());
      var unauthorizedCalls = 0;
      final client = ApiClient(
        client: MockClient((request) async {
          expect(request.headers['Authorization'], isNull);
          return http.Response('{"title":"Invalid email or password."}', 401);
        }),
        accessTokenProvider: storage.readAccessToken,
        onUnauthorized: () async => unauthorizedCalls++,
      );
      addTearDown(client.close);
      final repository = RemoteAuthRepository(AuthApiService(client));
      final provider = AuthProvider(AuthService(repository, storage));
      addTearDown(provider.dispose);
      await provider.login(email: 'hr@example.test', password: 'wrong');
      expect(
        provider.errorMessage,
        'Incorrect email or password. Please try again.',
      );
      expect(provider.session, isNull);
      expect(unauthorizedCalls, 0);
    },
  );

  test(
    'login maps the API session and sends the expected credentials',
    () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        expect(jsonDecode(request.body), {
          'email': 'hr@example.test',
          'password': 'ExamplePassword123!',
        });

        return http.Response(
          jsonEncode(_session().toJson()),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final apiClient = ApiClient(
        client: client,
        baseUri: Uri.parse('https://example.test/api/'),
      );

      final result = await AuthApiService(apiClient)
          .login(email: 'hr@example.test', password: 'ExamplePassword123!');
      apiClient.close();

      expect(result.user.isHr, isTrue);
      expect(result.user.email, 'hr@example.test');
    },
  );

  test('expired saved sessions are removed during restoration', () async {
    final store = _MemoryTokenStorage(
      _session(
        expiresAtUtc: DateTime.now().toUtc().subtract(
          const Duration(minutes: 1),
        ),
      ),
    );
    final service = AuthService(_FakeAuthRepository(_session()), store);

    expect(await service.restoreSession(), isNull);
    expect(store.session, isNull);
  });

  test(
    'API client sends bearer token and invokes unauthorized handler',
    () async {
      var unauthorizedCalls = 0;
      final client = MockClient((request) async {
        expect(request.headers['authorization'], 'Bearer access-token');
        return http.Response('{"title":"Unauthorized"}', 401);
      });
      final apiClient = ApiClient(
        client: client,
        baseUri: Uri.parse('https://example.test/api/'),
        accessTokenProvider: () async => 'access-token',
        onUnauthorized: () async => unauthorizedCalls++,
      );

      final response = await apiClient.get('employees');
      apiClient.close();

      expect(response.statusCode, 401);
      expect(unauthorizedCalls, 1);
    },
  );
}

AuthResponse _session({DateTime? expiresAtUtc}) => AuthResponse(
  accessToken: 'access-token',
  expiresAtUtc:
      expiresAtUtc ?? DateTime.now().toUtc().add(const Duration(minutes: 30)),
  user: const AuthUser(
    userId: '00000000-0000-4000-8000-000000000001',
    email: 'hr@example.test',
    accountType: AuthUser.hrAccount,
    employeeId: null,
  ),
);

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<AuthResponse?> refresh(String token) async => null;

  @override
  Future<void> logout(String token) async {}

  _FakeAuthRepository(this.session);

  final AuthResponse session;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async => session;
}

class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage([this.session]);

  AuthResponse? session;

  @override
  Future<void> clearSession() async {
    session = null;
  }

  @override
  Future<String?> readAccessToken() async => session?.accessToken;

  @override
  Future<AuthResponse?> readSession() async => session;

  @override
  Future<void> saveSession(AuthResponse value) async {
    session = value;
  }
}
