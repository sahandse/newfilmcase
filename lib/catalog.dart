import 'package:flutter/material.dart';

/// Single Episode Model
class Episode {
  final int number;
  final String title;
  final int durationMinutes;
  final Color color;
  final String? streamUrl;

  const Episode({
    required this.number,
    required this.title,
    required this.durationMinutes,
    required this.color,
    this.streamUrl,
  });
}

/// Core Movie & Series Data Model
class Movie {
  final String id;
  final String title;
  final String genre;
  final Color color;
  final Color darkColor;
  final double rating;
  final String synopsis;
  final String year;
  final bool isSeries;
  final int seasonsCount;
  final double continueProgress;
  final List<Episode> episodes;
  final Map<String, String> streamSources;

  const Movie({
    required this.id,
    required this.title,
    required this.genre,
    required this.color,
    required this.darkColor,
    required this.rating,
    required this.synopsis,
    this.year = '2026',
    this.isSeries = false,
    this.seasonsCount = 1,
    this.continueProgress = 0.0,
    this.episodes = const [],
    this.streamSources = const {},
  });

  /// Factory constructor to parse standard OMDb API response
  factory Movie.fromOmdb(Map<String, dynamic> json, {Color? customColor}) {
    final title = (json['Title'] as String?) ?? 'بدون عنوان';
    final genre = (json['Genre'] as String?) ?? 'درام';
    final rating = double.tryParse('${json['imdbRating']}') ?? 7.5;
    final synopsis = (json['Plot'] as String?) ?? '';
    final year = (json['Year'] as String?) ?? '2026';
    final isSeries = (json['Type'] as String?) == 'series';
    final c = customColor ?? const Color(0xFFFF6A00);

    return Movie(
      id: (json['imdbID'] as String?) ?? 'tt0000000',
      title: title,
      genre: genre.split(',').first.trim(),
      color: c,
      darkColor: Color.lerp(c, const Color(0xFF0B0B0D), 0.85)!,
      rating: rating,
      synopsis: synopsis,
      year: year,
      isSeries: isSeries,
      seasonsCount: int.tryParse('${json['totalSeasons']}') ?? 1,
    );
  }

  /// Factory constructor to parse Upera API content
  factory Movie.fromUpera(Map<String, dynamic> json, {Color? customColor}) {
    final title = (json['name_fa'] ?? json['name'] ?? 'بدون عنوان') as String;
    final isSeries = (json['type'] as String?) == 'series';
    final rate = double.tryParse('${json['rate'] ?? json['imdb_rate']}') ?? 7.5;
    final overview = (json['overview_fa'] ?? json['overview'] ?? '') as String;
    final c = customColor ?? const Color(0xFF1E6BFF);

    return Movie(
      id: '${json['id'] ?? json['provider_id'] ?? 'up-0'}',
      title: title,
      genre: (json['genre'] as String?) ?? 'سینمایی',
      color: c,
      darkColor: Color.lerp(c, const Color(0xFF0B0B0D), 0.85)!,
      rating: rate,
      synopsis: overview,
      year: '${json['year'] ?? '2026'}',
      isSeries: isSeries,
    );
  }
}

/// Catalog Repository Interface
abstract interface class CatalogRepository {
  Future<List<Movie>> getFeatured();
  Future<List<Movie>> getContinueWatching();
  Future<List<Movie>> getTop10();
  Future<List<Movie>> getLatest();
  Future<List<Movie>> getByCategory(String category);
  Future<Movie?> getById(String id);
}

/// In-memory Mock Repository populated with the reference HTML prototype dataset
class MockCatalogRepository implements CatalogRepository {
  @override
  Future<List<Movie>> getFeatured() async => [narenjCatalog[0], narenjCatalog[4]];

  @override
  Future<List<Movie>> getContinueWatching() async => narenjCatalog.take(4).toList();

  @override
  Future<List<Movie>> getTop10() async => narenjCatalog;

  @override
  Future<List<Movie>> getLatest() async => narenjCatalog;

  @override
  Future<List<Movie>> getByCategory(String category) async {
    if (category == 'همه') return narenjCatalog;
    return narenjCatalog.where((m) => m.genre.contains(category)).toList();
  }

  @override
  Future<Movie?> getById(String id) async {
    try {
      return narenjCatalog.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// The 8 canonical titles from the film-app-ui.html design prototype
final List<Movie> narenjCatalog = [
  const Movie(
    id: 'film-1',
    title: 'شب‌های سرد',
    genre: 'درام',
    color: Color(0xFFFF6A00),
    darkColor: Color(0xFF3B1200),
    rating: 8.4,
    synopsis: 'زنی که پس از ده سال به شهر کودکی‌اش برمی‌گردد و با رازی قدیمی روبه‌رو می‌شود.',
    continueProgress: 0.38,
    isSeries: true,
    seasonsCount: 2,
    episodes: [
      Episode(number: 1, title: 'قسمت ۱: بازگشت', durationMinutes: 45, color: Color(0xFFFF6A00)),
      Episode(number: 2, title: 'قسمت ۲: خانه پدری', durationMinutes: 48, color: Color(0xFFE0457B)),
      Episode(number: 3, title: 'قسمت ۳: نامه گمشده', durationMinutes: 42, color: Color(0xFF1E6BFF)),
      Episode(number: 4, title: 'قسمت ۴: راز سایه‌ها', durationMinutes: 50, color: Color(0xFF7C3AED)),
      Episode(number: 5, title: 'قسمت ۵: رویارویی', durationMinutes: 52, color: Color(0xFFEF4444)),
    ],
    streamSources: {
      '1080p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      '720p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      '480p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
    },
  ),
  const Movie(
    id: 'film-2',
    title: 'ردپای آبی',
    genre: 'هیجان',
    color: Color(0xFF1E6BFF),
    darkColor: Color(0xFF06122E),
    rating: 7.9,
    synopsis: 'تعقیبی نفس‌گیر در بندری که هیچ‌کس در آن اسم واقعی‌اش را نمی‌گوید.',
    continueProgress: 0.55,
  ),
  const Movie(
    id: 'film-3',
    title: 'باغ آینه',
    genre: 'عاشقانه',
    color: Color(0xFFE0457B),
    darkColor: Color(0xFF2A0716),
    rating: 8.1,
    synopsis: 'دو غریبه، یک باغ قدیمی و نامه‌هایی که هرگز ارسال نشدند.',
    continueProgress: 0.22,
  ),
  const Movie(
    id: 'film-4',
    title: 'پایتخت ۷',
    genre: 'کمدی',
    color: Color(0xFFFFB703),
    darkColor: Color(0xFF3A2600),
    rating: 7.6,
    synopsis: 'ماجراهای تازه یک خانواده شلوغ در یک ماه پر از اتفاق.',
    continueProgress: 0.80,
  ),
  const Movie(
    id: 'film-5',
    title: 'سیاره تنها',
    genre: 'علمی‌تخیلی',
    color: Color(0xFF7C3AED),
    darkColor: Color(0xFF0F0626),
    rating: 8.7,
    synopsis: 'آخرین ایستگاه فضایی سیگنالی از زمین می‌گیرد؛ سیگنالی که نباید وجود داشته باشد.',
    isSeries: true,
    seasonsCount: 2,
    episodes: [
      Episode(number: 1, title: 'قسمت ۱: سکوت کیهانی', durationMinutes: 52, color: Color(0xFF7C3AED)),
      Episode(number: 2, title: 'قسمت ۲: مدار ناشناخته', durationMinutes: 49, color: Color(0xFF06B6D4)),
      Episode(number: 3, title: 'قسمت ۳: سیگنال پنهان', durationMinutes: 55, color: Color(0xFF10B981)),
      Episode(number: 4, title: 'قسمت ۴: افق رویداد', durationMinutes: 58, color: Color(0xFFFF6A00)),
    ],
  ),
  const Movie(
    id: 'film-6',
    title: 'کوچه رازها',
    genre: 'معمایی',
    color: Color(0xFF10B981),
    darkColor: Color(0xFF02261B),
    rating: 8.0,
    synopsis: 'کارآگاهی بازنشسته، یک پرونده بسته‌شده و یک کوچه بن‌بست.',
  ),
  const Movie(
    id: 'film-7',
    title: 'بادبان',
    genre: 'ماجرایی',
    color: Color(0xFF06B6D4),
    darkColor: Color(0xFF032A33),
    rating: 7.8,
    synopsis: 'سفری دریایی برای یافتن گنجی که شاید فقط افسانه باشد.',
  ),
  const Movie(
    id: 'film-8',
    title: 'آخرین ایستگاه',
    genre: 'درام',
    color: Color(0xFFEF4444),
    darkColor: Color(0xFF2B0707),
    rating: 8.2,
    synopsis: 'یک شب، یک قطار و تصمیمی که زندگی چند نفر را عوض می‌کند.',
  ),
];
