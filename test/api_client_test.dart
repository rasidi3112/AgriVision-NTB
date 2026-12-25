import 'dart:convert';
import 'dart:io';

import 'package:agrivision_ntb/services/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient clientFor(Future<http.Response> Function(http.Request) handler) =>
    ApiClient(httpClient: MockClient(handler), baseUrl: 'https://api.test/');

Matcher failsWith(ApiFailure failure) =>
    throwsA(isA<ApiException>().having((e) => e.failure, 'failure', failure));

void main() {
  test('sends JSON and decodes the answer', () async {
    late http.Request sent;
    final api = clientFor((request) async {
      sent = request;
      return http.Response.bytes(utf8.encode('{"answer":"Padi 🌾"}'), 200);
    });
    final body = await api.postJson('/api/v1/consult', {'a': 1});
    expect(body['answer'], 'Padi 🌾');
    expect(sent.url.toString(), 'https://api.test/api/v1/consult');
    expect(json.decode(sent.body), {'a': 1});
  });

  test('says when no server address was built in', () {
    expect(
      ApiClient(baseUrl: '').getJson('/health'),
      failsWith(ApiFailure.notConfigured),
    );
  });

  test('separates connection, client, limit and server failures', () async {
    expect(
      clientFor((_) => throw const SocketException('x')).getJson('/'),
      failsWith(ApiFailure.unreachable),
    );
    for (final (code, failure) in [
      (422, ApiFailure.rejected),
      (429, ApiFailure.rateLimited),
      (503, ApiFailure.serviceError),
    ]) {
      await expectLater(
        clientFor((_) async => http.Response('{}', code)).getJson('/'),
        failsWith(failure),
      );
    }
    expect(
      clientFor((_) async => http.Response('<html>', 200)).getJson('/'),
      failsWith(ApiFailure.serviceError),
    );
  });
}
