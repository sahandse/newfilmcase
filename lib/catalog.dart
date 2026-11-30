import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth.dart';

class Episode {
  final int number, minutes;
  final String id;
  final String title;
  final Map<String, Uri> sources;
  final Map<String,String> captions;
  final Duration? introEnd;
  const Episode(this.number, this.title, this.minutes, {this.id = '',this.sources = const {},this.captions = const {},this.introEnd});
}
class Movie {
  final String id, title, genre, synopsis, type;
  final String posterUrl;
  final Color color;
  final double rating;
  final int year;
  final List<Episode> episodes;
  final Map<String, Uri> sources;
  final Map<String,String> captions;
  final Duration? introEnd;
  const Movie(this.id, this.title, this.genre, this.color, this.rating, this.synopsis,
    {this.posterUrl = '',this.type = 'فیلم', this.year = 2026, this.episodes = const [], this.sources = const {},this.captions = const {},this.introEnd});
  factory Movie.fromApi(Map<String,dynamic> j) => Movie('${j['id']}','${j['title'] ?? ''}','${j['genre'] ?? ''}',const Color(0xFFFF6A00),double.tryParse('${j['rating']}')??0,'${j['synopsis']??''}',
    posterUrl:'${j['poster_url']??''}',type:j['type']=='series'?'سریال':('${j['genre']}'.contains('انیمیشن')?'انیمیشن':'فیلم'),year:int.tryParse('${j['year']}')??0,
    episodes:(j['episodes'] as List? ?? []).map((e)=>Episode(int.tryParse('${e['number']}')??1,'${e['title']}',int.tryParse('${e['minutes']}')??0,id:'${e['id']}')).toList());
  factory Movie.fromOmdb(Map<String, dynamic> json) => Movie(
    '${json['imdbID'] ?? ''}', '${json['Title'] ?? ''}',
    json['Genre'] == 'N/A' ? '' : '${json['Genre'] ?? ''}', const Color(0xFFFF6A00),
    double.tryParse('${json['imdbRating']}') ?? 0,
    json['Plot'] == 'N/A' ? '' : '${json['Plot'] ?? ''}',
    type: json['Type'] == 'series' ? 'سریال' : 'فیلم',
    year: int.tryParse('${json['Year']}'.split('–').first) ?? 0);
}
abstract interface class CatalogRepository {
  Future<List<Movie>> fetch();
}
class MockCatalogRepository implements CatalogRepository {
  @override
  Future<List<Movie>> fetch() async => movies;
}
class ApiCatalogRepository implements CatalogRepository {
  final AuthClient auth;
  ApiCatalogRepository(this.auth);
  @override
  Future<List<Movie>> fetch() async {
    final response=await auth.client.get(Uri.parse('${auth.apiBase}/catalog'),headers:auth.headers).timeout(const Duration(seconds:20));
    if(response.statusCode!=200) throw const AuthFailure('دریافت کاتالوگ سرور انجام نشد.');
    final data=jsonDecode(response.body) as Map<String,dynamic>;
    return (data['items'] as List).map((e)=>Movie.fromApi(e as Map<String,dynamic>)).toList();
  }
}
// Production adapters return the same Movie model. OMDb supplies metadata,
// never streaming URLs, episode rights, SMS authentication or subscriptions.
const sampleEpisodes = [
  Episode(1,'سیگنال ناشناس',44), Episode(2,'آن سوی زمین',45),
  Episode(3,'مدار خاموش',46), Episode(4,'آخرین پیام',47), Episode(5,'بازگشت',48),
];
const movies = [
  Movie('mock-1','شب‌های سرد','درام',Color(0xFFFF6A00),8.4,'زنی که پس از ده سال به شهر کودکی‌اش برمی‌گردد و با رازی قدیمی روبه‌رو می‌شود.'),
  Movie('mock-2','ردپای آبی','هیجان',Color(0xFF1E6BFF),7.9,'تعقیبی نفس‌گیر در بندری که هیچ‌کس در آن اسم واقعی‌اش را نمی‌گوید.'),
  Movie('mock-3','باغ آینه','عاشقانه',Color(0xFFE0457B),8.1,'دو غریبه، یک باغ قدیمی و نامه‌هایی که هرگز ارسال نشدند.'),
  Movie('mock-4','پایتخت ۷','کمدی',Color(0xFFFFB703),7.6,'ماجراهای تازه یک خانواده شلوغ در یک ماه پر از اتفاق.',type: 'سریال',episodes: sampleEpisodes),
  Movie('mock-5','سیاره تنها','علمی‌تخیلی',Color(0xFF7C3AED),8.7,'آخرین ایستگاه فضایی سیگنالی از زمین می‌گیرد؛ سیگنالی که نباید وجود داشته باشد.',type: 'سریال',episodes: sampleEpisodes),
  Movie('mock-6','کوچه رازها','معمایی',Color(0xFF10B981),8.0,'کارآگاهی بازنشسته، یک پرونده بسته‌شده و یک کوچه بن‌بست.',type: 'سریال',episodes: sampleEpisodes),
  Movie('mock-7','بادبان','ماجرایی',Color(0xFF06B6D4),7.8,'سفری دریایی برای یافتن گنجی که شاید فقط افسانه باشد.',type: 'انیمیشن'),
  Movie('mock-8','آخرین ایستگاه','درام',Color(0xFFEF4444),8.2,'یک شب، یک قطار و تصمیمی که زندگی چند نفر را عوض می‌کند.'),
  Movie('mock-9','دوست کوچک','خانوادگی',Color(0xFFF97316),8.0,'دوستی یک کودک و پرنده‌ای کوچک در سفری به خانه.',type: 'کودک'),
  Movie('mock-10','شهر ابری','فانتزی',Color(0xFF64748B),8.3,'شهری بالای ابرها و دری که تنها با یک قصه باز می‌شود.',type: 'انیمیشن'),
];
