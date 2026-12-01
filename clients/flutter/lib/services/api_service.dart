import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/title_item.dart';

/// The deployed Filmcase API is the only authoritative catalog.
class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'FILMCASE_API_URL', defaultValue: 'https://filmcase.ir/api.php',
  );
  final http.Client _client;
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> _get(String route, [Map<String, String> params = const {}]) async {
    final base = Uri.parse(baseUrl);
    final uri = base.replace(queryParameters: {...base.queryParameters, 'route': route, ...params});
    final res = await _client.get(uri, headers: {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw http.ClientException('API HTTP ${res.statusCode}', uri);
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (data is! Map<String, dynamic> || data.containsKey('error')) {
      throw const FormatException('Invalid Filmcase response');
    }
    return data;
  }

  List<TitleItem> _items(dynamic raw) {
    if (raw is! List) throw const FormatException('Missing catalog items');
    return raw.map((item) => TitleItem.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<Map<String, List<TitleItem>>> getHomeFeed() async {
    final data = await _get('home');
    return {for (final key in ['latest', 'movies', 'series', 'dubbed', 'episodes'])
      key: _items(data[key] ?? [])};
  }

  Future<List<TitleItem>> searchCatalog({String query = '', String kind = '', String language = '', String genre = '', String country = '', int page = 1}) async {
    final data = await _get('catalog', {
      'q': query.trim(), 'kind': kind, 'language': language,
      'genre': genre, 'country': country, 'page': '$page', 'limit': '48',
    });
    return _items(data['items']);
  }

  Future<TitleItem?> getTitleDetail(int id) async {
    try {
      final data = await _get('title', {'id': '$id'});
      return TitleItem.fromJson(data);
    } on http.ClientException catch (e) {
      if (e.message == 'API HTTP 404') return null;
      rethrow;
    }
  }

  void close() => _client.close();
}
