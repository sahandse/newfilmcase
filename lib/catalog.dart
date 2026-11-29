import 'package:flutter/material.dart';

class Movie {
  final String id, title, genre, synopsis;
  final Color color;
  final double rating;
  const Movie(this.id, this.title, this.genre, this.color, this.rating, this.synopsis);
  factory Movie.fromOmdb(Map<String, dynamic> json) => Movie(
    json['imdbID'] as String, json['Title'] as String,
    json['Genre'] as String? ?? '', const Color(0xFFFF6A00),
    double.tryParse('${json['imdbRating']}') ?? 0,
    json['Plot'] as String? ?? '');
}
abstract interface class CatalogRepository {
  Future<List<Movie>> fetch();
}
class MockCatalogRepository implements CatalogRepository {
  @override
  Future<List<Movie>> fetch() async => movies;
}
const movies = [
  Movie('mock-1','شب‌های سرد','درام',Color(0xFFFF6A00),8.4,'زنی پس از ده سال به شهر کودکی‌اش برمی‌گردد و با رازی قدیمی روبه‌رو می‌شود.'),
  Movie('mock-2','ردپای آبی','هیجان',Color(0xFF1E6BFF),7.9,'تعقیبی نفس‌گیر در بندری که هیچ‌کس اسم واقعی‌اش را نمی‌گوید.'),
  Movie('mock-3','باغ آینه','عاشقانه',Color(0xFFE0457B),8.1,'دو غریبه، یک باغ قدیمی و نامه‌هایی که هرگز ارسال نشدند.'),
  Movie('mock-4','پایتخت ۷','کمدی',Color(0xFFFFB703),7.6,'ماجراهای تازه یک خانواده شلوغ.'),
  Movie('mock-5','سیاره تنها','علمی‌تخیلی',Color(0xFF7C3AED),8.7,'آخرین ایستگاه فضایی سیگنالی از زمین می‌گیرد.'),
  Movie('mock-6','کوچه رازها','معمایی',Color(0xFF10B981),8,'کارآگاهی بازنشسته و یک پرونده بسته‌شده.'),
  Movie('mock-7','بادبان','ماجرایی',Color(0xFF06B6D4),7.8,'سفری دریایی برای یافتن گنج.'),
  Movie('mock-8','آخرین ایستگاه','درام',Color(0xFFEF4444),8.2,'یک شب، یک قطار و تصمیمی بزرگ.'),
];
