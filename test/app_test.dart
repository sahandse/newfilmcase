import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:filmcase/auth.dart';
import 'package:filmcase/auth_screens.dart';
import 'package:filmcase/editorial.dart';
import 'package:filmcase/admin.dart';
import 'package:filmcase/cinema_screens.dart';
import 'package:filmcase/theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:filmcase/main.dart';
import 'package:filmcase/catalog.dart';
import 'package:filmcase/components.dart';
import 'package:filmcase/store.dart';
import 'package:filmcase/screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {SharedPreferences.setMockInitialValues({});FlutterSecureStorage.setMockInitialValues({});});
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final font = FontLoader('Vazirmatn');
    final ByteData data = await rootBundle.load('assets/fonts/Vazirmatn.ttf');
    font.addFont(Future.value(data));
    await font.load();
  });
  Future<void> launch(WidgetTester tester,Size size,{bool tv = false}) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(FilmcaseApp(tv: tv));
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
    await tester.scrollUntilVisible(find.text('لیست من'),250,scrollable:find.descendant(of:find.byType(DetailsScreen),matching:find.byType(Scrollable)).first);
    await tester.tap(find.text('لیست من'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('saved'),contains('mock-2'));
    expect(tester.takeException(),isNull);
  });
  testWidgets('OTP uses the real API contract and normalizes Persian digits', (tester) async {
    final auth = AuthClient(endpoint: 'https://api.example.com/index.php',client: MockClient((request) async {
      final data = jsonDecode(request.body) as Map<String,dynamic>;
      if(request.url.queryParameters['action'] == 'otp/request') {
        expect(data['target'],'09123456789');
        return http.Response(jsonEncode({'id':'challenge-1','expires_in':120}),200,headers:{'content-type':'application/json; charset=utf-8'});
      }
      expect(data['code'],'654321');
      return http.Response(jsonEncode({'token':'test-token','user':{'id':'1','name':'کاربر','phone':'09123456789'}}),200,headers:{'content-type':'application/json; charset=utf-8'});
    }));
    addTearDown(auth.dispose);
    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: auth)));
    await tester.enterText(find.byType(TextField),'۰۹۱۲۳۴۵۶۷۸۹');
    await tester.tap(find.text('دریافت کد ورود'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'۶۵۴۳۲۱');
    await tester.tap(find.text('ورود'));
    await tester.pumpAndSettle();
    expect(auth.user?.phone,'09123456789');
    expect(tester.takeException(),isNull);
  });
  test('Local admin drafts stay hidden until explicitly published', () async {
    final auth = AuthClient();final store = EditorialStore(auth);
    addTearDown(() {store.dispose();auth.dispose();});
    await store.save(const CinemaEntry(id:'',kind:'news',title:'خبر آزمایشی',source:'https://www.imdb.com/news/movie'));
    expect(await store.fetch('news'),isEmpty);
    final draft = (await store.fetch('news',admin:true)).single;
    await store.save(CinemaEntry.fromJson({...draft.toJson(),'status':'published'}));
    expect((await store.fetch('news')).single.title,'خبر آزمایشی');
    await store.delete(store.entries.single);
    expect(await store.fetch('news'),isEmpty);
  });
  testWidgets('Admin creates a box office entry and publishes into public view', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1100,900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = FilmcaseStore();addTearDown(store.dispose);
    Widget shell(Widget child) => MaterialApp(theme:FilmcaseTheme.data,locale:const Locale('fa'),supportedLocales:const [Locale('fa')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,home:child);
    await tester.pumpWidget(shell(AdminScreen(store:store)));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),matchesGoldenFile('goldens/admin.png'));
    await tester.tap(find.text('افزودن'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0),'فیلم بررسی چیدمان');
    await tester.enterText(fields.at(1),'این داده فقط برای تست است.');
    await tester.enterText(fields.at(4),'2026-11-29');
    await tester.enterText(fields.at(6),'1');
    await tester.enterText(fields.at(7),'12300000');
    await tester.scrollUntilVisible(find.text('انتشار در پیش‌نمایش محلی'),300,scrollable: find.descendant(of:find.byKey(const ValueKey('editor-scroll')),matching:find.byType(Scrollable)).first);
    await tester.tap(find.text('انتشار در پیش‌نمایش محلی'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminScreen),findsOneWidget);
    final items = await store.editorial.fetch('boxoffice');
    expect(items.single.gross,12300000);
    await tester.pumpWidget(shell(CinemaHub(store:store.editorial,initial:'boxoffice')));
    await tester.pumpAndSettle();
    expect(find.text('فیلم بررسی چیدمان'),findsOneWidget);
    await expectLater(find.byType(MaterialApp),matchesGoldenFile('goldens/boxoffice.png'));
    expect(tester.takeException(),isNull);
  });
  test('OMDb metadata adapter handles missing rating', () {
    final m = Movie.fromOmdb({'imdbID':'tt1','Title':'Test','imdbRating':'N/A','Genre':'N/A','Plot':'N/A','Type':'series','Year':'2020–2026'});
    expect(m.rating,0);expect(m.type,'سریال');expect(m.year,2020);expect(m.sources,isEmpty);
  });
}
