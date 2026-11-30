import 'package:flutter/material.dart';
import 'theme.dart';
import 'catalog.dart';
import 'components.dart';
import 'store.dart';
import 'fa.dart';
import 'player.dart';
import 'auth_screens.dart';
import 'server_connection.dart';
import 'dart:convert';
import 'auth.dart';
import 'package:url_launcher/url_launcher.dart';

void openDetails(BuildContext context,Movie movie,FilmcaseStore store) => Navigator.of(context).push(
  MaterialPageRoute<void>(builder: (_) => DetailsScreen(movie: movie,store: store)));
Future<void> openPlayer(BuildContext context,Movie movie,{int episode = 0,AuthClient? auth}) async {
  Map<String,Uri>? resolved;
  if(auth?.configured==true){
    try{final response=await auth!.client.post(Uri.parse('${auth.apiBase}/catalog/${movie.id}/playback'),headers:auth.headers,body:jsonEncode({if(movie.episodes.isNotEmpty)'episode_id':movie.episodes[episode].id})).timeout(const Duration(seconds:30));final data=jsonDecode(response.body) as Map<String,dynamic>;if(response.statusCode!=200)throw AuthFailure('${data['message']??'لینک پخش دریافت نشد.'}');resolved=(data['sources'] as Map? ?? {}).map((k,v)=>MapEntry('$k',Uri.parse('$v')));}catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));return;}
  }
  if(!context.mounted)return;
  final episodes = movie.episodes;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (playerContext) => PlayerScreen(
    title: episodes.isEmpty ? movie.title : '${movie.title} • قسمت ${Fa.number(episode+1)}',
    sources: resolved ?? (episodes.isEmpty ? movie.sources : episodes[episode].sources),
    captions: episodes.isEmpty ? movie.captions : episodes[episode].captions,
    introEnd: episodes.isEmpty ? movie.introEnd : episodes[episode].introEnd,
    next: episodes.isNotEmpty && episode+1 < episodes.length ? () {
      Navigator.pop(playerContext);
      openPlayer(context,movie,episode: episode+1,auth: auth);
    } : null,
  )));
}
class DetailsScreen extends StatelessWidget {
  final Movie movie;
  final FilmcaseStore store;
  const DetailsScreen({super.key,required this.movie,required this.store});
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 760),child: ListView(padding: const EdgeInsets.all(14),children: [
      Stack(children: [
        Center(child: SizedBox(width: 330,child: ClipRRect(borderRadius: BorderRadius.circular(14),child: PosterArt(movie: movie)))),
        PositionedDirectional(top: 10,start: 10,child: CircleAvatar(backgroundColor: Colors.black54,child: BackButton(onPressed: () => Navigator.pop(context)))),
      ]),
      const SizedBox(height: 14),Text(movie.title,style: const TextStyle(fontSize: 28,fontWeight: FontWeight.w900)),
      Wrap(spacing: 6,children: [Chip(label: Text(movie.genre)),Chip(label: Text('★ ${Fa.number(movie.rating)}')),
        Chip(label: Text('${Fa.number(movie.year)} • ${movie.type}'))]),
      Padding(padding: const EdgeInsets.symmetric(vertical: 12),child: Text(movie.synopsis,style: const TextStyle(color: FilmcaseTheme.muted,height: 1.9))),
      FilledButton.icon(onPressed: () => openPlayer(context,movie,auth: store.auth),icon: const Icon(Icons.play_arrow),
        label: Text(movie.episodes.isEmpty ? 'پخش فیلم' : 'پخش قسمت ۱')),
      const SizedBox(height: 8),ListenableBuilder(listenable: store,builder: (_,child) => Row(children: [
        Expanded(child: TextButton.icon(onPressed: () => store.toggle(movie),icon: Icon(store.saved.contains(movie.id) ? Icons.check : Icons.add),label: const Text(Fa.myList))),
        const SizedBox(width: 8),
        Expanded(child: TextButton.icon(onPressed: () async {
          if(!store.auth.configured){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('ابتدا سرور را متصل کنید.')));return;}
          try{final response=await store.auth.client.post(Uri.parse('${store.auth.apiBase}/catalog/${movie.id}/playback'),headers:store.auth.headers,body:jsonEncode({if(movie.episodes.isNotEmpty)'episode_id':movie.episodes.first.id}));final data=jsonDecode(response.body) as Map<String,dynamic>;if(response.statusCode!=200)throw AuthFailure('${data['message']}');final links=data['downloads'] as Map? ?? {};if(!context.mounted)return;await showModalBottomSheet<void>(context:context,builder:(_)=>SafeArea(child:ListView(shrinkWrap:true,children:[if(links.isEmpty)const ListTile(title:Text('لینک دانلود موجود نیست.')),for(final e in links.entries)ListTile(title:Text('${e.key}'),trailing:const Icon(Icons.download),onTap:()=>launchUrl(Uri.parse('${e.value}'),mode:LaunchMode.externalApplication))])));}catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}
        },
          icon: const Icon(Icons.download_outlined),label: const Text('دانلود'))),
      ])),
      if(movie.episodes.isNotEmpty) ...[
        const Padding(padding: EdgeInsets.symmetric(vertical: 18),child: Text('قسمت‌ها • فصل ۱',style: TextStyle(fontSize: 18,fontWeight: FontWeight.w900))),
        for(final entry in movie.episodes.indexed) Padding(padding: const EdgeInsets.only(bottom: 8),child: FocusCard(
          onTap: () => openPlayer(context,movie,episode: entry.$1,auth: store.auth),child: Container(color: FilmcaseTheme.card,padding: const EdgeInsets.all(8),
            child: Row(children: [SizedBox(width: 92,child: PosterArt(movie: movie,ratio: 16/9,showTitle: false)),const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
                Text('قسمت ${Fa.number(entry.$2.number)} • ${entry.$2.title}',style: const TextStyle(fontSize: 12,fontWeight: FontWeight.w800)),
                Text('${Fa.number(entry.$2.minutes)} دقیقه',style: const TextStyle(color: FilmcaseTheme.muted,fontSize: 11)),
              ])),const SizedBox(width: 10),const Icon(Icons.play_circle_outline),
            ])))),
      ],
      const SizedBox(height: 16),Text(store.auth.configured?'کاتالوگ متصل به سرور فیلم کیس':Fa.mockNotice,style: TextStyle(fontSize: 11,color: FilmcaseTheme.muted)),
    ])))));
}
class FeatureBody extends StatelessWidget {
  final int tab;
  final bool tv;
  final FilmcaseStore store;
  final ValueChanged<Movie> onMovie;
  const FeatureBody({super.key,required this.tab,required this.store,required this.onMovie,this.tv = false});
  @override
  Widget build(BuildContext context) {
    if(tab == 2) return SearchScreen(store: store,onMovie: onMovie);
    if(tab == 1) return ListView(padding: const EdgeInsets.fromLTRB(20,20,20,110),children: [
      const PageTitle(Fa.categories,'داستان بعدی‌ات را پیدا کن'),
      LayoutBuilder(builder: (_,box) => Wrap(spacing: 12,runSpacing: 12,children: store.catalog.map((m) => SizedBox(
        width: (box.maxWidth-12)/(box.maxWidth > 700 ? 3 : 2)-4,
        child: PosterCard(movie: m,ratio: 1.65,onTap: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => Scaffold(
          appBar: AppBar(title: Text(m.genre)),body: MovieGrid(movies: store.catalog.where((v) => v.genre == m.genre).toList(),onMovie: onMovie))))))).toList())),
    ]);
    if(tab == 3) return ListView(padding: const EdgeInsets.fromLTRB(20,20,20,110),children: [
      const PageTitle('جامعه فیلم کیس','جایی برای حرف زدن دربارهٔ داستان‌ها'),
      CommunityCards(onOpen: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => const DiscussionScreen()))),
      const SizedBox(height: 12),const InfoCard('این هفته چه دیدی؟','بخش جامعه در این نسخه با محتوای نمونه نمایش داده می‌شود.'),
    ]);
    return ListenableBuilder(listenable: store,builder: (_,child) => ListView(padding: const EdgeInsets.fromLTRB(20,20,20,110),children: [
      const PageTitle(Fa.profile,'دنیای تماشای شما'),
      ListTile(leading:const Icon(Icons.dns_outlined),title:const Text('اتصال به سرور فیلم کیس'),onTap:()=>Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>ServerConnectionScreen(store:store)))),
      const Center(child: CircleAvatar(radius: 36,backgroundColor: FilmcaseTheme.orange,child: Icon(Icons.person,size: 40,color: Colors.white))),
      const SizedBox(height: 12),Center(child: Text(store.auth.user?.name ?? 'مهمان',style: const TextStyle(fontSize: 22,fontWeight: FontWeight.w900))),
      const SizedBox(height: 16),
      FilledButton(onPressed: () {
        if(store.auth.user != null) {store.auth.logout().catchError((Object e) {if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));});return;}
        Navigator.push(context,MaterialPageRoute<void>(builder: (_) => LoginScreen(auth: store.auth,tv: tv)));
      },child: Text(store.auth.user == null ? 'ورود به حساب' : 'خروج از حساب')),
      const SizedBox(height: 16),const BadgeShelf(),
      ListTile(title: const Text('اشتراک فیلم کیس'),leading: const Icon(Icons.workspace_premium),trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()))),
      const SizedBox(height: 12),const Text(Fa.myList,style: TextStyle(fontSize: 18,fontWeight: FontWeight.w900)),
      if(store.saved.isEmpty) const Padding(padding: EdgeInsets.all(20),child: Text('هنوز اثری به لیست خود اضافه نکرده‌اید.')),
      for(final m in store.catalog.where((m) => store.saved.contains(m.id))) ListTile(title: Text(m.title),subtitle: Text(m.genre),
        leading: const Icon(Icons.bookmark,color: FilmcaseTheme.orange),onTap: () => onMovie(m),
        trailing: IconButton(tooltip: 'حذف از لیست',onPressed: () => store.toggle(m),icon: const Icon(Icons.close))),
      const SizedBox(height: 16),Text(store.auth.configured?'کاتالوگ متصل به سرور فیلم کیس':Fa.mockNotice,style: TextStyle(fontSize: 11,color: FilmcaseTheme.muted)),
    ]));
  }
}
class PageTitle extends StatelessWidget {
  final String title,subtitle;
  const PageTitle(this.title,this.subtitle,{super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 24),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    Text(title,style: const TextStyle(fontSize: 28,fontWeight: FontWeight.w900)),const SizedBox(height: 6),
    Text(subtitle,style: const TextStyle(color: FilmcaseTheme.muted)),
  ]));
}
class MovieGrid extends StatelessWidget {
  final List<Movie> movies;
  final ValueChanged<Movie> onMovie;
  const MovieGrid({super.key,required this.movies,required this.onMovie});
  @override
  Widget build(BuildContext context) => movies.isEmpty ? const Center(child: Text('اثری با این فیلترها پیدا نشد.')) :
    GridView.builder(padding: const EdgeInsets.fromLTRB(20,12,20,110),gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 180,childAspectRatio: 2/3,crossAxisSpacing: 12,mainAxisSpacing: 16),
      itemCount: movies.length,itemBuilder: (_,i) => PosterCard(movie: movies[i],onTap: () => onMovie(movies[i])));
}
class SearchScreen extends StatefulWidget {
  final FilmcaseStore store;
  final ValueChanged<Movie> onMovie;
  const SearchScreen({super.key,required this.store,required this.onMovie});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}
class _SearchScreenState extends State<SearchScreen> {
  String query = '',type = Fa.all,genre = Fa.all;
  double rating = 0;
  bool newest = false;
  String normalize(String value) => Fa.latin(value).replaceAll('ي','ی').replaceAll('ك','ک').replaceAll('\u200c','').replaceAll(' ','').toLowerCase();
  @override
  Widget build(BuildContext context) {
    final result = widget.store.catalog.where((m) => normalize(m.title).contains(normalize(query)) &&
      (type == Fa.all || type == m.type) && (genre == Fa.all || genre == m.genre) && m.rating >= rating).toList();
    if(newest) result.sort((a,b) => b.year.compareTo(a.year));
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20,20,20,8),child: TextField(onChanged: (v) => setState(() => query = v),
        decoration: const InputDecoration(hintText: 'نام فیلم یا سریال...',prefixIcon: Icon(Icons.search)))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20),child: SingleChildScrollView(scrollDirection: Axis.horizontal,
        child: Row(spacing: 6,children: Fa.filters.map((v) => ChoiceChip(label: Text(v),selected: type == v,
          onSelected: (_) => setState(() => type = v))).toList()))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20),child: Wrap(spacing: 12,crossAxisAlignment: WrapCrossAlignment.center,children: [
        DropdownButton<String>(value: genre,items: [Fa.all,...widget.store.catalog.map((m) => m.genre).toSet()].map((v) => DropdownMenuItem(value: v,child: Text(v))).toList(),
          onChanged: (v) => setState(() => genre = v!)),
        FilterChip(label: const Text('امتیاز ۸ به بالا'),selected: rating == 8,onSelected: (v) => setState(() => rating = v ? 8 : 0)),
        FilterChip(label: const Text('جدیدترین'),selected: newest,onSelected: (v) => setState(() => newest = v)),
        Text('${Fa.number(result.length)} نتیجه',style: const TextStyle(color: FilmcaseTheme.muted,fontSize: 12)),
      ])),
      Expanded(child: MovieGrid(movies: result,onMovie: widget.onMovie)),
    ]);
  }
}
class InfoCard extends StatelessWidget {
  final String title,body;
  const InfoCard(this.title,this.body,{super.key});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: FilmcaseTheme.card,borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      Text(title,style: const TextStyle(fontWeight: FontWeight.w900,fontSize: 13)),const SizedBox(height: 8),
      Text(body,style: const TextStyle(color: FilmcaseTheme.muted,height: 1.8,fontSize: 12)),
    ]));
}
class CommunityCards extends StatelessWidget {
  final VoidCallback onOpen;
  const CommunityCards({super.key,required this.onOpen});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_,box) {
    final cards = [
      InkWell(onTap: onOpen,borderRadius: BorderRadius.circular(16),child: const InfoCard('گفتگوی داغ: پایان «شب‌های سرد»','شما چه فکر می‌کنید؟ ورود به گفتگوی نمونه ←')),
      const InfoCard('نقد برتر هفته','نگاهی به داستان «سیاره تنها» • منتقد طلایی ★'),
      const BadgeShelf(),
    ];
    return Padding(padding: const EdgeInsets.symmetric(vertical: 8),child: box.maxWidth > 650 ? Row(crossAxisAlignment: CrossAxisAlignment.start,spacing: 12,
      children: cards.map((c) => Expanded(child: c)).toList()) : Column(spacing: 12,crossAxisAlignment: CrossAxisAlignment.stretch,children: cards));
  });
}
class BadgeShelf extends StatelessWidget {
  const BadgeShelf({super.key});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14),decoration: BoxDecoration(
    color: FilmcaseTheme.card,borderRadius: BorderRadius.circular(16)),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      const Text('بج‌های شما',style: TextStyle(fontSize: 13,fontWeight: FontWeight.w900)),const SizedBox(height: 12),
      Wrap(spacing: 12,runSpacing: 10,children: [
        for(final e in [(0xFFCD7F32,'تماشاگر'),(0xFFC0C0C0,'منتقد'),(0xFFFFB703,'همراه')]) Column(children: [
          CircleAvatar(radius: 14,backgroundColor: Color(e.$1),child: const Icon(Icons.star,size: 18,color: Colors.black)),
          const SizedBox(height: 5),Text(e.$2,style: const TextStyle(fontSize: 10,color: FilmcaseTheme.muted)),
        ]),
      ]),const SizedBox(height: 8),const Text('پیش‌نمایش بج‌ها',style: TextStyle(fontSize: 10,color: FilmcaseTheme.muted)),
    ]));
}
class DiscussionScreen extends StatefulWidget {
  const DiscussionScreen({super.key});
  @override
  State<DiscussionScreen> createState() => _DiscussionScreenState();
}
class _DiscussionScreenState extends State<DiscussionScreen> {
  final input = TextEditingController();
  final comments = ['به نظرم نامهٔ آخر، کل داستان را عوض کرد.'];
  @override
  void dispose() {input.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('گفتگوی نمونه')),
    body: Column(children: [const Padding(padding: EdgeInsets.all(16),child: Text('نظرات این صفحه فقط در همین نشست نمایش داده می‌شوند.')),
      Expanded(child: ListView(children: comments.map((c) => ListTile(leading: const CircleAvatar(child: Icon(Icons.person)),title: Text(c))).toList())),
      SafeArea(child: Padding(padding: const EdgeInsets.all(16),child: Row(children: [
        Expanded(child: TextField(controller: input,decoration: const InputDecoration(hintText: 'نظر شما...'))),
        IconButton(tooltip: 'ثبت نظر نمونه',onPressed: () {if(input.text.trim().isEmpty) return;setState(() => comments.add(input.text.trim()));input.clear();},icon: const Icon(Icons.send)),
      ]))),
    ]));
}
class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('اشتراک فیلم کیس')),
    body: ListView(padding: const EdgeInsets.all(24),children: [
      const PageTitle('داستان‌ها ادامه دارند','نمایش طرح‌ها؛ خرید پس از اتصال سرویس اشتراک فعال می‌شود.'),
      for(final plan in ['یک‌ماهه','سه‌ماهه','سالانه']) Padding(padding: const EdgeInsets.only(bottom: 12),child: Container(
        padding: const EdgeInsets.all(20),decoration: BoxDecoration(color: FilmcaseTheme.card,borderRadius: BorderRadius.circular(16),
          border: plan == 'سه‌ماهه' ? Border.all(color: FilmcaseTheme.orange) : null),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
          Text(plan,style: const TextStyle(fontSize: 24,fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),const Text('دسترسی به آرشیو • ادامه تماشا • کیفیت‌های مختلف',style: TextStyle(color: FilmcaseTheme.muted)),
          const SizedBox(height: 16),const FilledButton(onPressed: null,child: Text('خرید هنوز فعال نیست')),
        ]))),
    ]));
}
