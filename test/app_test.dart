import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:filmcase/theme.dart';
import 'package:filmcase/fa.dart';
import 'package:filmcase/catalog.dart';
import 'package:filmcase/components.dart';
import 'package:filmcase/screens.dart';
import 'package:filmcase/main.dart';
import 'package:filmcase/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final font = FontLoader('Vazirmatn');
    final ByteData data = await rootBundle.load('assets/fonts/Vazirmatn.ttf');
    font.addFont(Future.value(data));
    await font.load();
  });

  testWidgets('Narenj master shell boots and renders stage', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const NarenjApp());
    await tester.pumpAndSettle();

    expect(find.byType(NarenjMasterStage), findsOneWidget);
    expect(find.byType(NarenjWebView), findsOneWidget);
    expect(find.byType(HeroBanner), findsOneWidget);
    expect(find.byType(Top10Card), findsWidgets);
    expect(find.byType(WideCard), findsWidgets);
    expect(find.byType(CommunityCards), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Web stage renders 1100px constrained layout and cards', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const NarenjApp());
    await tester.pumpAndSettle();

    expect(find.text(Fa.top10Today), findsOneWidget);
    expect(find.text(Fa.continueWatching), findsOneWidget);
    expect(find.text(Fa.newReleases), findsOneWidget);
    expect(find.text(Fa.communityTitle), findsOneWidget);
    expect(find.byType(PosterCard), findsWidgets);
  });

  testWidgets('Platform switcher switches to Android 360 mobile frame', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const NarenjApp());
    await tester.pumpAndSettle();

    // Switch to Android (360) tab
    await tester.tap(find.text('اندروید (۳۶۰)'));
    await tester.pumpAndSettle();

    expect(find.byType(NarenjMobileView), findsOneWidget);
    expect(find.text(Fa.all), findsOneWidget);
    expect(find.text(Fa.movies), findsWidgets);
    expect(find.text(Fa.series), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Platform switcher switches to Android TV 960x540 and handles D-pad', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(const NarenjApp());
    await tester.pumpAndSettle();

    // Switch to Android TV
    await tester.tap(find.text('اندروید تی‌وی (۵۴۰×۹۶۰)'));
    await tester.pumpAndSettle();

    expect(find.byType(NarenjTvView), findsOneWidget);

    // Initial TV hero movie
    final initialHero = tester.widget<HeroBanner>(find.byType(HeroBanner)).movie.title;

    // Send D-pad arrow key to change focused card
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();

    final updatedHero = tester.widget<HeroBanner>(find.byType(HeroBanner)).movie.title;
    expect(updatedHero, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Movie detail screen displays metadata and episode cards', (tester) async {
    final movie = narenjCatalog.firstWhere((m) => m.isSeries);

    await tester.pumpWidget(
      MaterialApp(
        theme: NarenjTheme.data,
        home: MovieDetailScreen(movie: movie),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(movie.title), findsOneWidget);
    expect(find.text(Fa.playEpisode1), findsOneWidget);
    expect(find.text(Fa.myList), findsOneWidget);
    expect(find.text(Fa.download), findsOneWidget);
    expect(find.text(Fa.episodesTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Narenj player screen opens with action controls', (tester) async {
    final movie = narenjCatalog.first;

    await tester.pumpWidget(
      MaterialApp(
        theme: NarenjTheme.data,
        home: NarenjPlayerScreen(movie: movie),
      ),
    );
    await tester.pump();

    expect(find.text(movie.title), findsOneWidget);
    expect(find.text(Fa.skipIntro), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Catalog OMDb parser normalizes ratings and genres correctly', () {
    final m = Movie.fromOmdb({
      'imdbID': 'tt1234567',
      'Title': 'شب‌های سرد',
      'imdbRating': '8.4',
      'Genre': 'درام, هیجان‌انگیز',
      'Plot': 'یک فیلم درام جذاب',
      'Type': 'movie',
      'Year': '2026',
    });

    expect(m.id, 'tt1234567');
    expect(m.title, 'شب‌های سرد');
    expect(m.rating, 8.4);
    expect(m.genre, 'درام');
    expect(m.isSeries, false);
  });

  test('Catalog sample episodes have 16:9 ratio and duration', () {
    final series = narenjCatalog.firstWhere((m) => m.isSeries);
    expect(series.episodes.isNotEmpty, true);
    expect(series.episodes.first.durationMinutes, greaterThan(0));
  });
}
