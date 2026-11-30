import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'catalog.dart';

class NarenjStore extends ChangeNotifier {
  final CatalogRepository repository;
  NarenjStore({CatalogRepository? repository}) : repository = repository ?? MockCatalogRepository();
  List<Movie> catalog = [];
  final Set<String> saved = {};
  bool loading = true;
  String? error, phone;
  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      catalog = await repository.fetch();
      final prefs = await SharedPreferences.getInstance();
      saved.addAll(prefs.getStringList('saved') ?? []);
      phone = prefs.getString('preview-phone');
    } catch (_) { error = 'بارگذاری اطلاعات ممکن نشد. دوباره تلاش کنید.'; }
    loading = false;
    notifyListeners();
  }
  Future<void> toggle(Movie movie) async {
    saved.contains(movie.id) ? saved.remove(movie.id) : saved.add(movie.id);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('saved', saved.toList());
    } catch (_) { /* The session list remains usable if storage is blocked. */ }
  }
  Future<void> login(String value) async {
    phone = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('preview-phone', value);
  }
  Future<void> logout() async {
    phone = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('preview-phone');
  }
}
