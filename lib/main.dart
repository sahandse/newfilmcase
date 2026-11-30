import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme.dart';
import 'catalog.dart';
import 'components.dart';
import 'fa.dart';
import 'screens.dart';
import 'store.dart';
import 'auth_screens.dart';
import 'admin.dart';
import 'cinema_screens.dart';
import 'editorial.dart';
import 'server_connection.dart';

void main(List<String> args) => runApp(FilmcaseApp(tv: const bool.fromEnvironment('TV') || args.contains('--tv')));
class FilmcaseApp extends StatefulWidget {
  final FilmcaseStore? store;
  final bool tv;
  const FilmcaseApp({super.key,this.store,this.tv = const bool.fromEnvironment('TV')});
  @override
  State<FilmcaseApp> createState() => _FilmcaseAppState();
}
class _FilmcaseAppState extends State<FilmcaseApp> {
  late final store = widget.store ?? FilmcaseStore();
  @override
  void initState() {super.initState();store.load();}
  @override
  void dispose() {if(widget.store == null) store.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner: false,
    builder: (context,child) => Uri.base.queryParameters['preview']=='android' ? Center(child: SizedBox(width: 420,child: child)) : child!,
    title: Fa.brand,theme: FilmcaseTheme.data,locale: const Locale('fa'),
    supportedLocales: const [Locale('fa')],localizationsDelegates: GlobalMaterialLocalizations.delegates,
    shortcuts: {...WidgetsApp.defaultShortcuts,const SingleActivator(LogicalKeyboardKey.select): const ActivateIntent()},
    home: ListenableBuilder(listenable: store,builder: (context,_) {
      if(store.loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
      if(store.error != null) return Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min,children: [
        Text(store.error!),TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>ServerConnectionScreen(store:store))),child:const Text('تنظیم سرور')),FilledButton(onPressed: store.load,child: const Text('تلاش دوباره'))])));
      if(Uri.base.queryParameters['admin'] == '1' || Uri.base.path.endsWith('/admin')) return AdminScreen(store: store);
      final pairing = Uri.base.queryParameters['activate'];
      if(pairing != null) return DeviceApprovalScreen(auth: store.auth,code: pairing);
      if(store.catalog.isEmpty) return Scaffold(appBar:AppBar(title:const Text('فیلم کیس')),body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('هنوز اثری منتشر نشده است.'),TextButton(onPressed:store.load,child:const Text('دریافت دوباره')),TextButton(onPressed:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>ServerConnectionScreen(store:store))),child:const Text('تنظیم سرور'))])));
      return widget.tv ? TvHome(store: store) : Home(store: store);
    }));
}
class Home extends StatefulWidget {
  final FilmcaseStore store;
  const Home({super.key,required this.store});
  @override
  State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> {
  int tab = 0;
  String filter = Fa.all;
  void details(Movie movie) => openDetails(context,movie,widget.store);
  void navigate(int index) => setState(() => tab = index);
  void cinema(String section) => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => CinemaHub(store: widget.store.editorial,initial: section)));
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final mobile = constraints.maxWidth < 850;
    final catalog = widget.store.catalog.where((m) => filter == Fa.all || m.type == filter).toList();
    final hero = catalog.isEmpty ? widget.store.catalog.first : catalog.first;
    return Scaffold(extendBody: true,
      bottomNavigationBar: mobile ? ClipRect(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10,sigmaY: 10),
        child: ColoredBox(color: const Color(0xEE101014),child: SafeArea(top: false,child: NavigationBar(height: 66,
          selectedIndex: tab,onDestinationSelected: navigate,destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined),label: Fa.home),
            NavigationDestination(icon: Icon(Icons.grid_view),label: Fa.categories),
            NavigationDestination(icon: Icon(Icons.search),label: Fa.search),
            NavigationDestination(icon: Icon(Icons.forum_outlined),label: Fa.community),
            NavigationDestination(icon: Icon(Icons.person_outline),label: Fa.profile),
          ]))))) : null,
      body: SafeArea(bottom: false,child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100),
        child: Column(children: [
          if(!mobile && tab != 0) desktopNav(),
          Expanded(child: tab == 0 ? ListView(padding: EdgeInsets.only(bottom: mobile ? 110 : 36),children: [
            if(mobile) Padding(padding: const EdgeInsets.fromLTRB(14,14,14,6),child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [const Brand(),IconButton(tooltip: Fa.search,onPressed: () => navigate(2),icon: const Icon(Icons.search))])),
            if(mobile) Padding(padding: const EdgeInsets.symmetric(horizontal: 14),child: SingleChildScrollView(scrollDirection: Axis.horizontal,
              child: Row(spacing: 6,children: Fa.filters.map((v) => ChoiceChip(label: Text(v),selected: filter == v,
                onSelected: (_) => setState(() => filter = v))).toList()))),
            Stack(children: [
              Padding(padding: EdgeInsets.symmetric(horizontal: mobile ? 14 : 0),child: HeroBanner(movie: hero,
                height: mobile ? 300 : 430,mobile: mobile,onWatch: () => details(hero),
                onSave: () => widget.store.toggle(hero),saved: widget.store.saved.contains(hero.id))),
              if(!mobile) desktopNav(),
            ]),
            Padding(padding: EdgeInsets.symmetric(horizontal: mobile ? 14 : 36),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
              const SizedBox(height: 12),Wrap(spacing: 8,runSpacing: 8,children: CinemaSection.names.entries.map((e) => ActionChip(label: Text(e.value),avatar: Icon(iconFor(e.key),size: 16),onPressed: () => cinema(e.key))).toList()),
              const SizedBox(height: 8),Text(widget.store.auth.configured?'کاتالوگ متصل به سرور فیلم کیس':Fa.mockNotice,style: TextStyle(fontSize: 10,color: FilmcaseTheme.muted)),
              SectionRow(title: Fa.continuing,height: mobile ? 176 : 208,width: mobile ? 190 : 260,
                children: widget.store.catalog.take(4).indexed.map((e) => WideCard(movie: e.$2,progress: .3+e.$1*.08,onTap: () => details(e.$2))).toList()),
              SectionRow(title: Fa.top,height: mobile ? 210 : 220,width: mobile ? 124 : 144,
                children: widget.store.catalog.take(10).indexed.map((e) => Top10Card(movie: e.$2,rank: e.$1+1,compact: mobile,onTap: () => details(e.$2))).toList()),
              SectionRow(title: Fa.latest,height: mobile ? 210 : 280,width: mobile ? 106 : 150,
                children: catalog.map((m) => Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
                  PosterCard(movie: m,onTap: () => details(m)),const SizedBox(height: 6),
                  Text('${m.genre} • ★ ${Fa.number(m.rating)}',style: const TextStyle(fontSize: 11,color: FilmcaseTheme.muted)),
                ])).toList()),
              if(catalog.isEmpty) const Text('اثری در این دسته پیدا نشد.'),
              const SizedBox(height: 18),const Text('جامعه فیلم کیس',style: TextStyle(fontSize: 16,fontWeight: FontWeight.w900)),
              CommunityCards(onOpen: () => navigate(3)),
            ])),
          ]) : FeatureBody(tab: tab,store: widget.store,onMovie: details)),
        ])))));
  });
  Widget desktopNav() => Container(height: 72,padding: const EdgeInsets.symmetric(horizontal: 36),
    decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter,end: Alignment.bottomCenter,
      colors: [Color(0xAA000000),Colors.transparent])),
    child: Row(spacing: 14,children: [
      const Brand(),
      for(final item in [Fa.home,Fa.movie,Fa.series,Fa.animation,Fa.community]) TextButton(
        style: TextButton.styleFrom(backgroundColor: Colors.transparent,padding: const EdgeInsets.symmetric(horizontal: 6),
          foregroundColor: (item == Fa.home && tab == 0 && filter == Fa.all) || item == filter ? FilmcaseTheme.orange : FilmcaseTheme.text),
        onPressed: () => setState(() {if(item == Fa.community) {tab = 3;} else {tab = 0;filter = item == Fa.home ? Fa.all : item;}}),child: Text(item)),
      const Spacer(),PopupMenuButton<String>(tooltip: 'دنیای سینما',onSelected: cinema,itemBuilder: (_) => CinemaSection.names.entries.map((e) => PopupMenuItem(value: e.key,child: Text(e.value))).toList(),icon: const Icon(Icons.movie_outlined)),IconButton(tooltip: Fa.search,onPressed: () => navigate(2),icon: const Icon(Icons.search)),
      IconButton(tooltip: Fa.profile,onPressed: () => navigate(4),icon: const CircleAvatar(radius: 17,
        backgroundColor: FilmcaseTheme.orange,child: Icon(Icons.person,color: Colors.white,size: 20))),
    ]));
}
class TvHome extends StatefulWidget {
  final FilmcaseStore store;
  const TvHome({super.key,required this.store});
  @override
  State<TvHome> createState() => _TvHomeState();
}
class _TvHomeState extends State<TvHome> {
  late Movie selected = widget.store.catalog.first;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Padding(padding: const EdgeInsets.all(20),
    child: Row(children: [
      SizedBox(width: 72,child: Column(children: [
        const Tooltip(message: Fa.brand,child: Icon(Icons.movie_filter,color: FilmcaseTheme.orange,size: 28)),const SizedBox(height: 12),
        IconButton(tooltip: 'دنیای سینما',onPressed: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => CinemaHub(store: widget.store.editorial,tv: true))),icon: const Icon(Icons.movie_outlined)),
        const SizedBox(height: 12),
        for(final item in [(Icons.home,Fa.home),(Icons.search,Fa.search),(Icons.grid_view,Fa.categories),
          (Icons.forum_outlined,Fa.community),(Icons.person_outline,Fa.profile)]) Padding(padding: const EdgeInsets.only(bottom: 12),
            child: IconButton(tooltip: item.$2,iconSize: 26,onPressed: () {
              if(item.$2 == Fa.home) return;
              final tab = [Fa.home,Fa.categories,Fa.search,Fa.community,Fa.profile].indexOf(item.$2);
              Navigator.push(context,MaterialPageRoute<void>(builder: (_) => Scaffold(appBar: AppBar(title: Text(item.$2)),
                body: FeatureBody(tab: tab,store: widget.store,tv: true,onMovie: (m) => openDetails(context,m,widget.store)))));
            },icon: Icon(item.$1))),
      ])),
      const SizedBox(width: 16),Expanded(child: LayoutBuilder(builder: (context,box) {
        final heroHeight = box.maxHeight * .47;
        final rowHeight = (box.maxHeight-heroHeight)/2;
        final posterHeight = (rowHeight-44).clamp(42.0,200.0);
        final width = posterHeight*2/3;
        return Column(children: [
          SizedBox(height: heroHeight,child: HeroBanner(movie: selected,height: heroHeight,tv: true,
            onWatch: () => openDetails(context,selected,widget.store))),
          for(final entry in [Fa.latest,Fa.popular].indexed) SizedBox(height: rowHeight,child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
            Text(entry.$2,style: const TextStyle(fontSize: 18,fontWeight: FontWeight.w900)),
            Expanded(child: ListView.separated(scrollDirection: Axis.horizontal,padding: const EdgeInsets.symmetric(horizontal: 8,vertical: 8),
              clipBehavior: Clip.none,itemCount: widget.store.catalog.length,
              separatorBuilder: (_,i) => const SizedBox(width: 16),itemBuilder: (_,i) {
                final m = widget.store.catalog[(i+entry.$1*3)%widget.store.catalog.length];
                return Align(alignment: Alignment.topCenter,child: SizedBox(width: width,child: PosterCard(movie: m,tv: true,
                  autofocus: i == 0 && entry.$1 == 0,onTap: () => openDetails(context,m,widget.store),
                  onFocus: () => setState(() => selected = m))));
              })),
          ])),
        ]);
      })),
    ]))));
}
