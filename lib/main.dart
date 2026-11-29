import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme.dart';
import 'catalog.dart';
import 'components.dart';
import 'fa.dart';
import 'screens.dart';
import 'player.dart';

void main() => runApp(const NarenjApp());
class NarenjApp extends StatelessWidget {
  const NarenjApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner: false,
    title: 'نارنج',theme: NarenjTheme.data,locale: const Locale('fa'),
    supportedLocales: const [Locale('fa')],localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const Home());
}
class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> {
  Movie selected = movies.first;
  void details(Movie movie) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => Scaffold(
    appBar: AppBar(title: Text(movie.title)),body: ListView(padding: const EdgeInsets.all(20),children: [
      SizedBox(height: 320,child: PosterCard(movie: movie)),const SizedBox(height: 20),
      Text(movie.synopsis),Chip(label: Text(movie.genre)),
      FilledButton(onPressed: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => PlayerScreen(title: movie.title,sources: const {}))),child: const Text('پخش قسمت ۱')),
    ]))));
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    const tv = bool.fromEnvironment('TV');
    final mobile = constraints.maxWidth < 600;
    return Scaffold(bottomNavigationBar: !tv ? NavigationBar(backgroundColor: const Color(0xEE101014),
      selectedIndex: 0,onDestinationSelected: (index) {
        if(index == 0) return;
        if(index == 2) {showSearch<Movie?>(context: context,delegate: MovieSearch());return;}
        Navigator.push(context,MaterialPageRoute<void>(builder: (_) => ExtraScreen(['خانه','دسته‌ها','جستجو','جامعه','پروفایل'][index])));
      },destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined),label: Fa.home),
        NavigationDestination(icon: Icon(Icons.grid_view),label: Fa.categories),
        NavigationDestination(icon: Icon(Icons.search),label: Fa.search),
        NavigationDestination(icon: Icon(Icons.forum_outlined),label: Fa.community),
        NavigationDestination(icon: Icon(Icons.person_outline),label: Fa.profile),
      ]) : null,appBar: AppBar(title: const Text('نارنج',style: TextStyle(color: NarenjTheme.orange,fontWeight: FontWeight.w900)),
      actions: [IconButton(onPressed: () => showSearch<Movie?>(context: context,delegate: MovieSearch()),icon: const Icon(Icons.search))]),
      body: Row(children: [if(tv) const NavigationRail(destinations: [
        NavigationRailDestination(icon: Icon(Icons.home),label: Text(Fa.home)),
        NavigationRailDestination(icon: Icon(Icons.search),label: Text(Fa.search)),
      ],selectedIndex: 0),Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(padding: EdgeInsets.all(mobile ? 14 : 36),children: [
          HeroBanner(movie: selected,height: mobile ? 300 : tv ? 260 : 430,onWatch: () => details(selected)),
          if(!tv) SectionRow(title: Fa.continuing,height: 140,width: mobile ? 190 : 260,
            children: movies.take(4).map((m) => WideCard(movie: m,onTap: () => details(m))).toList()),
          if(!tv) SectionRow(title: Fa.top,children: List.generate(movies.length,(i) => Top10Card(movie: movies[i],rank: i+1,onTap: () => details(movies[i])))),
          for(final title in tv ? [Fa.latest,'پرطرفدار'] : [Fa.latest]) SectionRow(title: title,
            height: tv ? 180 : 240,width: tv ? 110 : mobile ? 106 : 150,
            children: movies.map((m) => PosterCard(movie: m,onTap: () => details(m),onFocus: () => setState(() => selected = m))).toList()),
        ]))))]));
  });
}
class MovieSearch extends SearchDelegate<Movie?> {
  MovieSearch():super(searchFieldLabel: Fa.search);
  @override
  List<Widget> buildActions(BuildContext context) => [IconButton(onPressed: () => query = '',icon: const Icon(Icons.clear))];
  @override
  Widget buildLeading(BuildContext context) => BackButton(onPressed: () => close(context,null));
  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);
  @override
  Widget buildSuggestions(BuildContext context) => ListView(children: movies.where((m) => m.title.contains(query)).map((m) => ListTile(title: Text(m.title),subtitle: Text(m.genre),onTap: () => close(context,m))).toList());
}
