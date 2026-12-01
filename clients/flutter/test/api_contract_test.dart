import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:filmcase_app/services/api_service.dart';

void main() {
  test('catalog passes query, filters and page to central API', () async {
    final api = ApiService(client: MockClient((request) async {
      expect(request.url.queryParameters['route'], 'catalog');
      expect(request.url.queryParameters['q'], 'عنوان');
      expect(request.url.queryParameters['language'], 'dubbed');
      expect(request.url.queryParameters['page'], '2');
      return http.Response(jsonEncode({'items': [], 'total': 0}), 200);
    }));
    addTearDown(api.close);
    expect(await api.searchCatalog(query: ' عنوان ', language: 'dubbed', page: 2), isEmpty);
  });
  test('server errors do not become an empty successful catalog', () async {
    final api = ApiService(client: MockClient((_) async => http.Response('{}', 503)));
    addTearDown(api.close);
    expect(api.getHomeFeed(), throwsA(isA<http.ClientException>()));
  });
  test('missing detail is distinct from broken response', () async {
    final api = ApiService(client: MockClient((_) async => http.Response('{}', 404)));
    addTearDown(api.close);
    expect(await api.getTitleDetail(999), isNull);
  });
  test('invalid success body is rejected', () async {
    final api = ApiService(client: MockClient((_) async => http.Response('[]', 200)));
    addTearDown(api.close);
    expect(api.searchCatalog(), throwsFormatException);
  });
}
