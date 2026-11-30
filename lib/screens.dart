import 'package:flutter/material.dart';
import 'theme.dart';
import 'catalog.dart';
import 'components.dart';
import 'store.dart';
import 'fa.dart';
import 'player.dart';

void openDetails(BuildContext context,Movie movie,NarenjStore store) => Navigator.of(context).push(
  MaterialPageRoute<void>(builder: (_) => DetailsScreen(movie: movie,store: store)));
void openPlayer(BuildContext context,Movie movie,{int episode = 0}) {
  final episodes = movie.episodes;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (playerContext) => PlayerScreen(
    title: episodes.isEmpty ? movie.title : '${movie.title} • قسمت ${Fa.number(episode+1)}',
    sources: episodes.isEmpty ? movie.sources : episodes[episode].sources,
    introEnd: const Duration(seconds: 60),
    next: episodes.isNotEmpty && episode+1 < episodes.length ? () {
      Navigator.pop(playerContext);
      openPlayer(context,movie,episode: episode+1);
    } : null,
  )));
}
class DetailsScreen extends StatelessWidget {
  final Movie movie;
  final NarenjStore store;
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
      Padding(padding: const EdgeInsets.symmetric(vertical: 12),child: Text(movie.synopsis,style: const TextStyle(color: NarenjTheme.muted,height: 1.9))),
      FilledButton.icon(onPressed: () => openPlayer(context,movie),icon: const Icon(Icons.play_arrow),
        label: Text(movie.episodes.isEmpty ? 'پخش فیلم' : 'پخش قسمت ۱')),
      const SizedBox(height: 8),ListenableBuilder(listenable: store,builder: (_,child) => Row(spacing: 8,children: [
        Expanded(child: TextButton.icon(onPressed: () => store.toggle(movie),icon: Icon(store.saved.contains(movie.id) ? Icons.check : Icons.add),label: const Text(Fa.myList))),
        Expanded(child: TextButton.icon(onPressed: () => showModalBottomSheet<void>(context: context,builder: (_) => const SafeArea(
          child: Padding(padding: EdgeInsets.all(24),child: Text('برای این اثر نمونه، فایل دانلود ثبت نشده است.')))),
          icon: const Icon(Icons.download_outlined),label: const Text('دانلود'))),
      ])),
      if(movie.episodes.isNotEmpty) ...[
        const Padding(padding: EdgeInsets.symmetric(vertical: 18),child: Text('قسمت‌ها • فصل ۱',style: TextStyle(fontSize: 18,fontWeight: FontWeight.w900))),
        for(final entry in movie.episodes.indexed) Padding(padding: const EdgeInsets.only(bottom: 8),child: FocusCard(
          onTap: () => openPlayer(context,movie,episode: entry.$1),child: Container(color: NarenjTheme.card,padding: const EdgeInsets.all(8),
            child: Row(spacing: 10,children: [SizedBox(width: 92,child: PosterArt(movie: movie,ratio: 16/9,showTitle: false)),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
                Text('قسمت ${Fa.number(entry.$2.number)} • ${entry.$2.title}',style: const TextStyle(fontSize: 12,fontWeight: FontWeight.w800)),
                Text('${Fa.number(entry.$2.minutes)} دقیقه',style: const TextStyle(color: NarenjTheme.muted,fontSize: 11)),
              ])),const Icon(Icons.play_circle_outline),
            ])))),
      ],
      const SizedBox(height: 16),const Text(Fa.mockNotice,style: TextStyle(fontSize: 11,color: NarenjTheme.muted)),
    ])))));
}
class FeatureBody extends StatelessWidget {
  final int tab;
  final NarenjStore store;
  final ValueChanged<Movie> onMovie;
  const FeatureBody({super.key,required this.tab,required this.store,required this.onMovie});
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
      const PageTitle('جامعه نارنج','جایی برای حرف زدن دربارهٔ داستان‌ها'),
      CommunityCards(onOpen: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => const DiscussionScreen()))),
      const SizedBox(height: 12),const InfoCard('این هفته چه دیدی؟','بخش جامعه در این نسخه با محتوای نمونه نمایش داده می‌شود.'),
    ]);
    return ListenableBuilder(listenable: store,builder: (_,child) => ListView(padding: const EdgeInsets.fromLTRB(20,20,20,110),children: [
      const PageTitle(Fa.profile,'دنیای تماشای شما'),
      const Center(child: CircleAvatar(radius: 36,backgroundColor: NarenjTheme.orange,child: Icon(Icons.person,size: 40,color: Colors.white))),
      const SizedBox(height: 12),Center(child: Text(store.phone == null ? 'مهمان' : Fa.number(store.phone!),style: const TextStyle(fontSize: 22,fontWeight: FontWeight.w900))),
      const SizedBox(height: 16),
      FilledButton(onPressed: () {
        if(store.phone != null) {store.logout();return;}
        Navigator.push(context,MaterialPageRoute<void>(builder: (_) => OtpScreen(store: store)));
      },child: Text(store.phone == null ? 'ورود به حساب' : 'خروج از حساب آزمایشی')),
      const SizedBox(height: 16),const BadgeShelf(),
      ListTile(title: const Text('اشتراک نارنج'),leading: const Icon(Icons.workspace_premium),trailing: const Icon(Icons.chevron_left),
        onTap: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => const SubscriptionScreen()))),
      const SizedBox(height: 12),const Text(Fa.myList,style: TextStyle(fontSize: 18,fontWeight: FontWeight.w900)),
      if(store.saved.isEmpty) const Padding(padding: EdgeInsets.all(20),child: Text('هنوز اثری به لیست خود اضافه نکرده‌اید.')),
      for(final m in store.catalog.where((m) => store.saved.contains(m.id))) ListTile(title: Text(m.title),subtitle: Text(m.genre),
        leading: const Icon(Icons.bookmark,color: NarenjTheme.orange),onTap: () => onMovie(m),
        trailing: IconButton(tooltip: 'حذف از لیست',onPressed: () => store.toggle(m),icon: const Icon(Icons.close))),
      const SizedBox(height: 16),const Text(Fa.mockNotice,style: TextStyle(fontSize: 11,color: NarenjTheme.muted)),
    ]));
  }
}
class PageTitle extends StatelessWidget {
  final String title,subtitle;
  const PageTitle(this.title,this.subtitle,{super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 24),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    Text(title,style: const TextStyle(fontSize: 28,fontWeight: FontWeight.w900)),const SizedBox(height: 6),
    Text(subtitle,style: const TextStyle(color: NarenjTheme.muted)),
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
  final NarenjStore store;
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
        Text('${Fa.number(result.length)} نتیجه',style: const TextStyle(color: NarenjTheme.muted,fontSize: 12)),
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
    decoration: BoxDecoration(color: NarenjTheme.card,borderRadius: BorderRadius.circular(16)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      Text(title,style: const TextStyle(fontWeight: FontWeight.w900,fontSize: 13)),const SizedBox(height: 8),
      Text(body,style: const TextStyle(color: NarenjTheme.muted,height: 1.8,fontSize: 12)),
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
    color: NarenjTheme.card,borderRadius: BorderRadius.circular(16)),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      const Text('بج‌های شما',style: TextStyle(fontSize: 13,fontWeight: FontWeight.w900)),const SizedBox(height: 12),
      Wrap(spacing: 12,runSpacing: 10,children: [
        for(final e in [(0xFFCD7F32,'تماشاگر'),(0xFFC0C0C0,'منتقد'),(0xFFFFB703,'همراه')]) Column(children: [
          CircleAvatar(radius: 14,backgroundColor: Color(e.$1),child: const Icon(Icons.star,size: 18,color: Colors.black)),
          const SizedBox(height: 5),Text(e.$2,style: const TextStyle(fontSize: 10,color: NarenjTheme.muted)),
        ]),
      ]),const SizedBox(height: 8),const Text('پیش‌نمایش بج‌ها',style: TextStyle(fontSize: 10,color: NarenjTheme.muted)),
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
      SafeArea(child: Padding(padding: const EdgeInsets.all(16),child: Row(spacing: 8,children: [
        Expanded(child: TextField(controller: input,decoration: const InputDecoration(hintText: 'نظر شما...'))),
        IconButton(tooltip: 'ثبت نظر نمونه',onPressed: () {if(input.text.trim().isEmpty) return;setState(() => comments.add(input.text.trim()));input.clear();},icon: const Icon(Icons.send)),
      ]))),
    ]));
}
class OtpScreen extends StatefulWidget {
  final NarenjStore store;
  const OtpScreen({super.key,required this.store});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}
class _OtpScreenState extends State<OtpScreen> {
  final phone = TextEditingController(),code = TextEditingController();
  bool sent = false;
  String? error;
  @override
  void dispose() {phone.dispose();code.dispose();super.dispose();}
  Future<void> submit() async {
    if(!sent) {
      final value = Fa.latin(phone.text.trim());
      if(!RegExp(r'^09[0-9]{9}$').hasMatch(value)) {setState(() => error = 'شماره همراه معتبر وارد کنید.');return;}
      setState(() {sent = true;error = null;});return;
    }
    if(Fa.latin(code.text.trim()) != '123456') {setState(() => error = 'کد نمونه صحیح نیست.');return;}
    await widget.store.login(Fa.latin(phone.text.trim()));
    if(mounted) Navigator.pop(context);
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('ورود به نارنج')),
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24),child: SizedBox(width: 360,child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,children: [
        const Brand(),const SizedBox(height: 24),Text(sent ? 'کد ورود' : 'خوش آمدید',style: const TextStyle(fontSize: 32,fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),const Text('ورود آزمایشی است؛ پیامکی ارسال نمی‌شود.',style: TextStyle(color: NarenjTheme.muted)),
        if(sent) const Text('کد نمایشی: ۱۲۳۴۵۶',style: TextStyle(color: NarenjTheme.orange)),const SizedBox(height: 24),
        TextField(controller: sent ? code : phone,keyboardType: TextInputType.number,textDirection: TextDirection.ltr,
          onSubmitted: (_) => submit(),decoration: InputDecoration(labelText: sent ? 'کد شش رقمی' : 'شماره همراه',errorText: error)),
        const SizedBox(height: 16),FilledButton(onPressed: submit,child: Text(sent ? 'تأیید کد نمونه' : 'دریافت کد آزمایشی')),
        if(sent) TextButton(onPressed: () => setState(() {sent = false;error = null;code.clear();}),child: const Text('تغییر شماره')),
      ])))));
}
class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('اشتراک نارنج')),
    body: ListView(padding: const EdgeInsets.all(24),children: [
      const PageTitle('داستان‌ها ادامه دارند','نمایش طرح‌ها؛ خرید پس از اتصال سرویس اشتراک فعال می‌شود.'),
      for(final plan in ['یک‌ماهه','سه‌ماهه','سالانه']) Padding(padding: const EdgeInsets.only(bottom: 12),child: Container(
        padding: const EdgeInsets.all(20),decoration: BoxDecoration(color: NarenjTheme.card,borderRadius: BorderRadius.circular(16),
          border: plan == 'سه‌ماهه' ? Border.all(color: NarenjTheme.orange) : null),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
          Text(plan,style: const TextStyle(fontSize: 24,fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),const Text('دسترسی به آرشیو • ادامه تماشا • کیفیت‌های مختلف',style: TextStyle(color: NarenjTheme.muted)),
          const SizedBox(height: 16),const FilledButton(onPressed: null,child: Text('خرید هنوز فعال نیست')),
        ]))),
    ]));
}
