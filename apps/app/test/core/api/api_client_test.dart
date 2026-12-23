import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_school_app/core/api/api_client.dart';

typedef AdapterHandler = Future<ResponseBody> Function(RequestOptions options);

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this._handler);

  final AdapterHandler _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handler(options);
  }
}

ResponseBody _jsonResponse(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('ApiClient headers', () {
    test('attaches Authorization, X-App-Version, X-Device-Id, and X-School-Id',
        () async {
      final tokenStore = MemoryTokenStore(
        initialTokens: const TokenPair(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
        ),
      );
      RequestOptions? captured;

      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '1.2.3',
          deviceIdProvider: () async => 'device-uuid-1',
          schoolIdProvider: () async => 'school-uuid-1',
        ),
        tokenStore: tokenStore,
        onUpdateRequired: (_) {},
        onSessionExpired: () async {},
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        captured = options;
        return _jsonResponse({'ok': true}, 200);
      });

      await dio.get<Map<String, dynamic>>('/students');

      expect(captured, isNotNull);
      expect(captured!.headers['Authorization'], 'Bearer access-1');
      expect(captured!.headers['X-App-Version'], '1.2.3');
      expect(captured!.headers['X-Device-Id'], 'device-uuid-1');
      expect(captured!.headers['X-School-Id'], 'school-uuid-1');
    });

    test('omits X-School-Id when null and omits Authorization on /auth/login',
        () async {
      final tokenStore = MemoryTokenStore(
        initialTokens: const TokenPair(
          accessToken: 'access-1',
          refreshToken: 'refresh-1',
        ),
      );
      RequestOptions? captured;

      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '1.0.0',
          deviceIdProvider: () async => 'device-uuid-1',
          schoolIdProvider: () async => null,
        ),
        tokenStore: tokenStore,
        onUpdateRequired: (_) {},
        onSessionExpired: () async {},
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        captured = options;
        return _jsonResponse({'ok': true}, 200);
      });

      await dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'phone': '0910000000', 'password': 'secret'},
      );

      expect(captured, isNotNull);
      expect(captured!.headers.containsKey('Authorization'), isFalse);
      expect(captured!.headers.containsKey('X-School-Id'), isFalse);
      expect(captured!.headers['X-App-Version'], '1.0.0');
      expect(captured!.headers['X-Device-Id'], 'device-uuid-1');
    });
  });

  group('ApiClient automatic token refresh', () {
    test('refreshes token on 401, persists rotated pair, and retries once',
        () async {
      final tokenStore = MemoryTokenStore(
        initialTokens: const TokenPair(
          accessToken: 'expired-access',
          refreshToken: 'old-refresh',
        ),
      );
      var refreshCalls = 0;
      var studentCalls = 0;
      Object? refreshBody;

      final refreshDio = Dio(
        BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
      );
      refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        refreshCalls++;
        refreshBody = options.data;
        expect(options.path, '/auth/refresh');
        expect(options.headers['X-Device-Id'], 'device-uuid-1');
        expect(options.headers['X-App-Version'], '1.0.0');
        return _jsonResponse(
          {
            'access_token': 'new-access',
            'refresh_token': 'new-refresh',
          },
          200,
        );
      });

      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '1.0.0',
          deviceIdProvider: () async => 'device-uuid-1',
          schoolIdProvider: () async => 'school-uuid-1',
        ),
        tokenStore: tokenStore,
        refreshDio: refreshDio,
        onUpdateRequired: (_) {},
        onSessionExpired: () async {},
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        studentCalls++;
        if (options.headers['Authorization'] == 'Bearer expired-access') {
          return _jsonResponse(
            {
              'error': {
                'code': 'UNAUTHENTICATED',
                'message': 'Token expired',
              },
            },
            401,
          );
        }
        expect(options.headers['Authorization'], 'Bearer new-access');
        return _jsonResponse({'items': []}, 200);
      });

      final response = await dio.get<Map<String, dynamic>>('/students');

      expect(response.statusCode, 200);
      expect(refreshCalls, 1);
      expect(studentCalls, 2);
      expect(refreshBody, {'refresh_token': 'old-refresh'});
      expect(await tokenStore.readAccessToken(), 'new-access');
      expect(await tokenStore.readRefreshToken(), 'new-refresh');
    });

    test('concurrent 401 responses trigger exactly one refresh call', () async {
      final tokenStore = MemoryTokenStore(
        initialTokens: const TokenPair(
          accessToken: 'expired-access',
          refreshToken: 'old-refresh',
        ),
      );
      var refreshCalls = 0;

      final refreshDio = Dio(
        BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
      );
      refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        refreshCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return _jsonResponse(
          {
            'access_token': 'rotated-access',
            'refresh_token': 'rotated-refresh',
          },
          200,
        );
      });

      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '1.0.0',
          deviceIdProvider: () async => 'device-uuid-1',
          schoolIdProvider: () async => 'school-uuid-1',
        ),
        tokenStore: tokenStore,
        refreshDio: refreshDio,
        onUpdateRequired: (_) {},
        onSessionExpired: () async {},
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        if (options.headers['Authorization'] == 'Bearer expired-access') {
          return _jsonResponse(
            {
              'error': {
                'code': 'UNAUTHENTICATED',
                'message': 'Expired',
              },
            },
            401,
          );
        }
        return _jsonResponse({'path': options.path}, 200);
      });

      final results = await Future.wait([
        dio.get<Map<String, dynamic>>('/students'),
        dio.get<Map<String, dynamic>>('/halaqat'),
      ]);

      expect(results[0].statusCode, 200);
      expect(results[1].statusCode, 200);
      expect(refreshCalls, 1);
    });

    test('T215: two processes sharing the token store never present the same refresh token twice', () async {
      // The app and the background sync are separate clients over the same secure storage.
      final tokenStore = MemoryTokenStore(
        initialTokens: const TokenPair(
          accessToken: 'expired-access',
          refreshToken: 'refresh-0',
        ),
      );
      final presented = <String>[];
      var generation = 0;
      Dio client() {
        final refreshDio = Dio(
          BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
        );
        refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          presented.add((options.data as Map)['refresh_token'] as String);
          await Future<void>.delayed(const Duration(milliseconds: 20));
          generation++;
          return _jsonResponse({
            'access_token': 'access-$generation',
            'refresh_token': 'refresh-$generation',
          }, 200);
        });
        final dio = createApiDio(
          config: ApiConfig(
            baseUrl: 'https://api.example.test/api/v1',
            appVersion: '1.0.0',
            deviceIdProvider: () async => 'device-uuid-1',
            schoolIdProvider: () async => 'school-uuid-1',
          ),
          tokenStore: tokenStore,
          refreshDio: refreshDio,
          onUpdateRequired: (_) {},
          onSessionExpired: () async {},
        );
        dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
          if (options.headers['Authorization'] == 'Bearer expired-access') {
            return _jsonResponse({
              'error': {'code': 'UNAUTHENTICATED', 'message': 'Expired'},
            }, 401);
          }
          return _jsonResponse({'path': options.path}, 200);
        });
        return dio;
      }

      final results = await Future.wait([
        client().get<Map<String, dynamic>>('/students'),
        client().get<Map<String, dynamic>>('/halaqat'),
      ]);

      expect(results.map((r) => r.statusCode), [200, 200]);
      expect(presented, [
        'refresh-0',
      ], reason: 'the second process reuses the pair the first one stored');
      expect(await tokenStore.readRefreshToken(), 'refresh-1');
    });

    test('clears tokens and calls onSessionExpired when refresh fails',
        () async {
      final tokenStore = MemoryTokenStore(
        initialTokens: const TokenPair(
          accessToken: 'expired-access',
          refreshToken: 'revoked-refresh',
        ),
      );
      var sessionExpiredCalls = 0;

      final refreshDio = Dio(
        BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
      );
      refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {
            'error': {
              'code': 'UNAUTHENTICATED',
              'message': 'Invalid refresh token',
            },
          },
          401,
        );
      });

      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '1.0.0',
          deviceIdProvider: () async => 'device-uuid-1',
        ),
        tokenStore: tokenStore,
        refreshDio: refreshDio,
        onUpdateRequired: (_) {},
        onSessionExpired: () async {
          sessionExpiredCalls++;
        },
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {
            'error': {
              'code': 'UNAUTHENTICATED',
              'message': 'Expired',
            },
          },
          401,
        );
      });

      await expectLater(
        () => dio.get<Map<String, dynamic>>('/me'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<ApiException>().having((e) => e.statusCode, 'status', 401),
          ),
        ),
      );

      expect(sessionExpiredCalls, 1);
      expect(await tokenStore.readAccessToken(), isNull);
      expect(await tokenStore.readRefreshToken(), isNull);
    });

    test('does not refresh when /auth/login returns 401', () async {
      final tokenStore = MemoryTokenStore(
        initialTokens: const TokenPair(
          accessToken: 'old',
          refreshToken: 'refresh-1',
        ),
      );
      var refreshCalls = 0;

      final refreshDio = Dio(
        BaseOptions(baseUrl: 'https://api.example.test/api/v1'),
      );
      refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        refreshCalls++;
        return _jsonResponse({}, 200);
      });

      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '1.0.0',
          deviceIdProvider: () async => 'device-uuid-1',
        ),
        tokenStore: tokenStore,
        refreshDio: refreshDio,
        onUpdateRequired: (_) {},
        onSessionExpired: () async {},
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {
            'error': {
              'code': 'UNAUTHENTICATED',
              'message': 'Wrong credentials',
            },
          },
          401,
        );
      });

      await expectLater(
        () => dio.post<Map<String, dynamic>>(
          '/auth/login',
          data: {'phone': '091', 'password': 'bad'},
        ),
        throwsA(
          isA<DioException>().having((e) => e.error, 'error', isA<ApiException>()),
        ),
      );
      expect(refreshCalls, 0);
    });
  });

  group('ApiClient 426 and error parsing', () {
    test('426 APP_UPDATE_REQUIRED notifies Riverpod state and throws ApiException',
        () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '0.9.0',
          deviceIdProvider: () async => 'device-uuid-1',
        ),
        tokenStore: MemoryTokenStore(),
        onUpdateRequired: (state) {
          container.read(appUpdateRequiredProvider.notifier).requireUpdate(state);
        },
        onSessionExpired: () async {},
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {
            'error': {
              'code': 'APP_UPDATE_REQUIRED',
              'message': 'Update the app to 2.0.0 or newer',
            },
          },
          426,
        );
      });

      await expectLater(
        () => dio.get<Map<String, dynamic>>('/me'),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 426)
                .having((e) => e.code, 'code', 'APP_UPDATE_REQUIRED')
                .having((e) => e.isUpdateRequired, 'isUpdateRequired', isTrue),
          ),
        ),
      );

      final updateState = container.read(appUpdateRequiredProvider);
      expect(updateState, isNotNull);
      expect(updateState!.message, 'Update the app to 2.0.0 or newer');
    });

    test('parses validation error details from unified error envelope', () async {
      final dio = createApiDio(
        config: ApiConfig(
          baseUrl: 'https://api.example.test/api/v1',
          appVersion: '1.0.0',
          deviceIdProvider: () async => 'device-uuid-1',
        ),
        tokenStore: MemoryTokenStore(),
        onUpdateRequired: (_) {},
        onSessionExpired: () async {},
      );
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse(
          {
            'error': {
              'code': 'VALIDATION_FAILED',
              'message': 'Validation failed',
              'details': ['phone must be valid'],
            },
          },
          422,
        );
      });

      await expectLater(
        () => dio.post<Map<String, dynamic>>('/students', data: {}),
        throwsA(
          isA<DioException>().having(
            (e) => e.error,
            'error',
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having((e) => e.code, 'code', 'VALIDATION_FAILED')
                .having((e) => e.details, 'details', ['phone must be valid']),
          ),
        ),
      );
    });
  });
}
