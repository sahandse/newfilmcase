import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'catalog.dart';
import 'auth.dart';
import 'editorial.dart';

class FilmcaseStore extends ChangeNotifier {
  final CatalogRepository? repository;
  final AuthClient auth;
  late final EditorialStore editorial = EditorialStore(auth);
  FilmcaseStore({CatalogRepository? repository,AuthClient? auth}) : repository = repository,auth = auth ?? AuthClient() {this.auth.addListener(notifyListeners);}
  List<Movie> catalog = [];
  final Set<String> saved = {};
  bool loading = true;
  String? error;
  String? get phone => auth.user?.phone;
  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await auth.initializeEndpoint();
      catalog = await (repository ?? (auth.configured ? ApiCatalogRepository(auth) : MockCatalogRepository())).fetch();
      final prefs = await SharedPreferences.getInstance();
      saved.addAll(prefs.getStringList('saved') ?? []);
      await auth.restore();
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
  @override
  void dispose() {auth.removeListener(notifyListeners);editorial.dispose();auth.dispose();super.dispose();}
}
