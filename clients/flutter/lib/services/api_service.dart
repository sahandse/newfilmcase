import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/title_item.dart';

class ApiService {
  // Supports both local backend (PC server & Android emulator) and GitHub Pages remote fallback
  static const String localEmulatorBase = 'http://10.0.2.2:8000/api.php';
  static const String localDeviceBase = 'http://192.168.1.100:8000/api.php';
  static const String localHostBase = 'http://127.0.0.1:8000/api.php';
  static const String githubPagesData = 'https://sahandse.github.io/newfilmcase/data';

  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, List<TitleItem>>> getHomeFeed() async {
    // Attempt local server first
    try {
      final res = await _client.get(Uri.parse('$localEmulatorBase?route=home')).timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return _parseHomeJson(data);
      }
    } catch (_) {}

    try {
      final res = await _client.get(Uri.parse('$localHostBase?route=home')).timeout(const Duration(seconds: 2));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return _parseHomeJson(data);
      }
    } catch (_) {}

    // Fallback to GitHub Pages live data
    try {
      final res = await _client.get(Uri.parse('$githubPagesData/home.json')).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return _parseHomeJson(data);
      }
    } catch (_) {}

    return {
      'latest': [],
      'movies': [],
      'series': [],
      'dubbed': [],
    };
  }

  Map<String, List<TitleItem>> _parseHomeJson(Map<String, dynamic> data) {
    List<TitleItem> parseList(dynamic raw) {
      if (raw is! List) return [];
      return raw.map((item) => TitleItem.fromJson(item as Map<String, dynamic>)).toList();
    }

    return {
      'latest': parseList(data['latest']),
      'movies': parseList(data['movies']),
      'series': parseList(data['series']),
      'dubbed': parseList(data['dubbed']),
    };
  }

  Future<List<TitleItem>> searchCatalog({String query = '', String kind = ''}) async {
    try {
      final uri = Uri.parse('$localEmulatorBase?route=catalog&q=${Uri.encodeComponent(query)}&kind=$kind');
      final res = await _client.get(uri).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        return items.map((i) => TitleItem.fromJson(i as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    try {
      final res = await _client.get(Uri.parse('$githubPagesData/catalog.json')).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        var list = items.map((i) => TitleItem.fromJson(i as Map<String, dynamic>)).toList();
        if (query.isNotEmpty) {
          list = list.where((t) => t.displayName.contains(query) || t.title.toLowerCase().contains(query.toLowerCase())).toList();
        }
        if (kind.isNotEmpty) {
          list = list.where((t) => t.kind == kind).toList();
        }
        return list;
      }
    } catch (_) {}

    return [];
  }

  Future<TitleItem?> getTitleDetail(int id) async {
    try {
      final res = await _client.get(Uri.parse('$localEmulatorBase?route=title&id=$id')).timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        return TitleItem.fromJson(data);
      }
    } catch (_) {}

    try {
      final res = await _client.get(Uri.parse('$githubPagesData/titles.json')).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        if (data.containsKey(id.toString())) {
          return TitleItem.fromJson(data[id.toString()] as Map<String, dynamic>);
        }
      }
    } catch (_) {}

    return null;
  }
}
