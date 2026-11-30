import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:narenj/main.dart';
import 'package:narenj/catalog.dart';
import 'package:narenj/components.dart';
import 'package:narenj/store.dart';
import 'package:narenj/screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  setUpAll(() async {
    final font = FontLoader('Vazirmatn');
    final ByteData data = await rootBundle.load('assets/fonts/Vazirmatn.ttf');
    font.addFont(Future.value(data));
    await font.load();
  });
  Future<void> launch(WidgetTester tester,Size size,{bool tv = false}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(NarenjApp(tv: tv));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
  }
  for(final entry in {'phone': const Size(360,740),'web': const Size(1100,900),'tv': const Size(960,540)}.entries) {
    testWidgets('${entry.key}: renders without overflow', (tester) async {
      await launch(tester,entry.value,tv: entry.key == 'tv');
      expect(find.byType(HeroBanner),findsOneWidget);
      await expectLater(find.byType(MaterialApp),matchesGoldenFile('goldens/${entry.key}.png'));
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('TV D-pad changes the hero and select opens details', (tester) async {
    await launch(tester,const Size(960,540),tv: true);
    final before = tester.widget<HeroBanner>(find.byType(HeroBanner)).movie.id;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    final after = tester.widget<HeroBanner>(find.byType(HeroBanner)).movie.id;
    expect(after,isNot(before));
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.byType(DetailsScreen),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('Search filters, card navigation and persistent watchlist', (tester) async {
    await launch(tester,const Size(360,740));
    await tester.tap(find.byIcon(Icons.search).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'ردپای');
    await tester.pumpAndSettle();
    expect(find.byType(PosterCard),findsOneWidget);
    await tester.tap(find.byType(PosterCard));
    await tester.pumpAndSettle();
    expect(find.byType(DetailsScreen),findsOneWidget);
    await tester.tap(find.text('لیست من'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('saved'),contains('mock-2'));
    expect(tester.takeException(),isNull);
  });
  testWidgets('Preview OTP validates Persian numbers', (tester) async {
    final store = NarenjStore();
    addTearDown(store.dispose);
    await tester.pumpWidget(MaterialApp(home: OtpScreen(store: store)));
    await tester.enterText(find.byType(TextField),'۰۹۱۲۳۴۵۶۷۸۹');
    await tester.tap(find.text('دریافت کد آزمایشی'));
    await tester.pumpAndSettle();
    expect(find.text('کد نمایشی: ۱۲۳۴۵۶'),findsOneWidget);
    await tester.enterText(find.byType(TextField),'۱۲۳۴۵۶');
    await tester.tap(find.text('تأیید کد نمونه'));
    await tester.pumpAndSettle();
    expect(store.phone,'09123456789');
    expect(tester.takeException(),isNull);
  });
  test('OMDb metadata adapter handles missing rating', () {
    final m = Movie.fromOmdb({'imdbID':'tt1','Title':'Test','imdbRating':'N/A','Genre':'N/A','Plot':'N/A','Type':'series','Year':'2020–2026'});
    expect(m.rating,0);expect(m.type,'سریال');expect(m.year,2020);expect(m.sources,isEmpty);
  });
}
