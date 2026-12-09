import 'dart:async';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:spine/core/api/api_client.dart';
import 'package:spine/core/api/api_exception.dart';

import '../../support/fake_secure_store.dart';

void main() {
  ApiClient apiWith(MockClient client, {FakeSecureStore? store}) =>
      ApiClient(client, host: 'example.test', store: store);

  test('a 200 answer is decoded', () async {
    final api = apiWith(
      MockClient((_) async => http.Response('[{"id":"1"}]', 200)),
    );
    final json = await api.getJson(api.uri('/objects'));
    expect(json, isA<List<dynamic>>());
  });

  test('404 becomes NotFoundException', () async {
    final api = apiWith(MockClient((_) async => http.Response('', 404)));
    expect(
      () => api.getJson(api.uri('/objects/9')),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('500 becomes ServerException with the status', () async {
    final api = apiWith(MockClient((_) async => http.Response('', 503)));
    expect(
      () => api.getJson(api.uri('/objects')),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'status', 503),
      ),
    );
  });

  test('429 becomes RateLimitedException', () async {
    final api = apiWith(MockClient((_) async => http.Response('', 429)));
    expect(
      () => api.getJson(api.uri('/objects')),
      throwsA(isA<RateLimitedException>()),
    );
  });

  test('SocketException becomes NoConnectionException', () async {
    final api = apiWith(
      MockClient((_) async => throw const SocketException('down')),
    );
    expect(
      () => api.getJson(api.uri('/objects')),
      throwsA(isA<NoConnectionException>()),
    );
  });

  test('invalid JSON becomes BadResponseException', () async {
    final api = apiWith(
      MockClient((_) async => http.Response('not json', 200)),
    );
    expect(
      () => api.getJson(api.uri('/objects')),
      throwsA(isA<BadResponseException>()),
    );
  });

  test('the token becomes a Bearer header', () async {
    final store = FakeSecureStore(token: 'secret-token');
    late http.Request seen;
    final api = apiWith(
      MockClient((request) async {
        seen = request;
        return http.Response('[]', 200);
      }),
      store: store,
    );
    await api.getJson(api.uri('/objects'));
    expect(seen.headers['Authorization'], 'Bearer secret-token');
  });

  test('a host can opt out of the token header', () async {
    final store = FakeSecureStore(token: 'secret-token');
    late http.Request seen;
    final api = ApiClient(
      MockClient((request) async {
        seen = request;
        return http.Response('[]', 200);
      }),
      host: 'example.test',
      store: store,
      sendToken: false,
    );
    await api.getJson(api.uri('/objects'));
    expect(seen.headers.containsKey('Authorization'), isFalse);
  });

  test('a 401 signs out before the exception is thrown', () async {
    var signedOut = 0;
    final api = ApiClient(
      MockClient((_) async => http.Response('', 401)),
      host: 'example.test',
      onUnauthorized: () async {
        signedOut++;
      },
    );
    await expectLater(
      api.getJson(api.uri('/objects')),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(signedOut, 1);
  });

  test('the User-Agent identifies the app on every request', () async {
    late http.Request seen;
    final api = ApiClient(
      MockClient((request) async {
        seen = request;
        return http.Response('[]', 200);
      }),
      host: 'example.test',
      userAgent: 'Spine/test',
    );
    await api.getJson(api.uri('/objects'));
    expect(seen.headers['User-Agent'], 'Spine/test');
  });

  test('a request that never answers becomes NoConnection after 10 s', () {
    fakeAsync((async) {
      final api = apiWith(MockClient((_) => Completer<http.Response>().future));
      Object? error;
      unawaited(
        api.getJson(api.uri('/slow')).catchError((Object caught) {
          error = caught;
          return null;
        }),
      );
      async.elapse(const Duration(seconds: 11));
      expect(error, isA<NoConnectionException>());
    });
  });
}
