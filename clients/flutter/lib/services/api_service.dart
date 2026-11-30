import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../models/title_item.dart';

class ApiService {
  static const String githubPagesData = 'https://sahandse.github.io/newfilmcase/data';
  static const String localEmulatorBase = 'http://10.0.2.2:8000/api.php';
  static const String localHostBase = 'http://127.0.0.1:8000/api.php';

  final http.Client _client;
  static Map<String, dynamic>? _cachedTitlesMap;
  static List<TitleItem>? _cachedCatalogList;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Returns the complete home feed (hero slider items, movies, series, dubbed).
  /// Falls back to bundled offline assets to guarantee the app is NEVER empty.
  Future<Map<String, List<TitleItem>>> getHomeFeed() async {
    // 1. Try Live GitHub Pages remote CDN first
    try {
      final res = await _client
          .get(Uri.parse('$githubPagesData/home.json'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final parsed = _parseHomeJson(data);
        if ((parsed['latest'] ?? []).isNotEmpty) {
          return parsed;
        }
      }
    } catch (_) {}

    // 2. Try Local Development Backend if reachable
    try {
      final res = await _client
          .get(Uri.parse('$localEmulatorBase?route=home'))
          .timeout(const Duration(milliseconds: 800));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final parsed = _parseHomeJson(data);
        if ((parsed['latest'] ?? []).isNotEmpty) {
          return parsed;
        }
      }
    } catch (_) {}

    // 3. Guaranteed bundled asset fallback: instant 0ms offline display
    try {
      final raw = await rootBundle.loadString('assets/data/home.json');
      final data = json.decode(raw) as Map<String, dynamic>;
      return _parseHomeJson(data);
    } catch (e) {
      if (kDebugMode) print('Asset home load error: $e');
    }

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
      return raw
          .map((item) => TitleItem.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    final latest = parseList(data['latest']);
    var movies = parseList(data['movies']);
    var series = parseList(data['series']);
    var dubbed = parseList(data['dubbed']);

    // If sub-lists are empty in API, split from latest
    if (movies.isEmpty && latest.isNotEmpty) {
      movies = latest.where((t) => !t.isSeries).toList();
    }
    if (series.isEmpty && latest.isNotEmpty) {
      series = latest.where((t) => t.isSeries).toList();
    }
    if (dubbed.isEmpty && latest.isNotEmpty) {
      dubbed = latest.where((t) => t.hasDubbed).toList();
    }

    return {
      'latest': latest,
      'movies': movies,
      'series': series,
      'dubbed': dubbed,
    };
  }

  /// Search catalog by query or category/kind with instant offline fallback
  Future<List<TitleItem>> searchCatalog({String query = '', String kind = ''}) async {
    List<TitleItem> allItems = [];

    // Check memory cache first
    if (_cachedCatalogList != null && _cachedCatalogList!.isNotEmpty) {
      allItems = _cachedCatalogList!;
    } else {
      // 1. Try remote
      try {
        final res = await _client
            .get(Uri.parse('$githubPagesData/catalog.json'))
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final items = data['items'] as List<dynamic>? ?? [];
          allItems = items.map((i) => TitleItem.fromJson(i as Map<String, dynamic>)).toList();
          _cachedCatalogList = allItems;
        }
      } catch (_) {}

      // 2. Fallback to bundled asset
      if (allItems.isEmpty) {
        try {
          final raw = await rootBundle.loadString('assets/data/catalog.json');
          final data = json.decode(raw) as Map<String, dynamic>;
          final items = data['items'] as List<dynamic>? ?? [];
          allItems = items.map((i) => TitleItem.fromJson(i as Map<String, dynamic>)).toList();
          _cachedCatalogList = allItems;
        } catch (e) {
          if (kDebugMode) print('Asset catalog load error: $e');
        }
      }
    }

    var filtered = List<TitleItem>.from(allItems);
    if (query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      filtered = filtered.where((t) {
        return t.displayName.toLowerCase().contains(q) ||
            t.title.toLowerCase().contains(q) ||
            (t.genre?.toLowerCase().contains(q) ?? false) ||
            t.year.contains(q);
      }).toList();
    }

    if (kind.isNotEmpty) {
      filtered = filtered.where((t) => t.kind == kind).toList();
    }

    return filtered;
  }

  /// Fetches single title detail including full episodes, seasons and media sources
  Future<TitleItem?> getTitleDetail(int id) async {
    // Check in-memory titles cache
    if (_cachedTitlesMap != null && _cachedTitlesMap!.containsKey(id.toString())) {
      return TitleItem.fromJson(_cachedTitlesMap![id.toString()] as Map<String, dynamic>);
    }

    // 1. Try remote live data
    try {
      final res = await _client
          .get(Uri.parse('$githubPagesData/titles.json'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        _cachedTitlesMap = data;
        if (data.containsKey(id.toString())) {
          return TitleItem.fromJson(data[id.toString()] as Map<String, dynamic>);
        }
      }
    } catch (_) {}

    // 2. Try bundled asset titles
    try {
      final raw = await rootBundle.loadString('assets/data/titles.json');
      final data = json.decode(raw) as Map<String, dynamic>;
      _cachedTitlesMap = data;
      if (data.containsKey(id.toString())) {
        return TitleItem.fromJson(data[id.toString()] as Map<String, dynamic>);
      }
    } catch (e) {
      if (kDebugMode) print('Asset titles load error: $e');
    }

    return null;
  }
}
