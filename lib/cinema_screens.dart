import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'editorial.dart';
import 'theme.dart';
import 'components.dart';
import 'admin.dart' show iconFor;
import 'fa.dart';
import 'cinema_date.dart';

String grouped(int value) => Fa.number('$value'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'),(_) => '٬'));
Future<void> openCinemaSource(BuildContext context,String value) async {
  final uri = Uri.tryParse(value);
  if(uri == null || uri.scheme != 'https') return;
  try {
    if(!await launchUrl(uri,mode: LaunchMode.externalApplication)) throw Exception();
  } catch(_) {if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('باز کردن منبع ممکن نشد.')));}
}
class CinemaHub extends StatefulWidget {
  final EditorialStore store;
  final String initial;
  final bool tv;
  const CinemaHub({super.key,required this.store,this.initial = 'news',this.tv = false});
  @override
  State<CinemaHub> createState() => _CinemaHubState();
}
class _CinemaHubState extends State<CinemaHub> {
  late String section = widget.initial;
  late Future<List<CinemaEntry>> pending;
  String? week;
  @override
  void initState() {super.initState();load();}
  void load() {pending = widget.store.fetch(section);}
  void change(String value) => setState(() {section = value;week = null;load();});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Brand(),actions: [
    IconButton(tooltip: 'منبع در IMDb',onPressed: () => openCinemaSource(context,CinemaSection.sources[section]!),icon: const Icon(Icons.open_in_new)),
  ]),body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100),child: Column(children: [
    Padding(padding: const EdgeInsets.symmetric(horizontal: 20,vertical: 8),child: SingleChildScrollView(scrollDirection: Axis.horizontal,child: Row(spacing: 8,
      children: CinemaSection.names.entries.map((e) => ChoiceChip(label: Text(e.value),avatar: Icon(iconFor(e.key),size: 18),selected: section == e.key,
        onSelected: (_) => change(e.key))).toList()))),
    Expanded(child: FutureBuilder<List<CinemaEntry>>(future: pending,builder: (context,snapshot) {
      if(snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
      if(snapshot.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min,children: [Text('${snapshot.error}'),
        TextButton(onPressed: () => setState(load),child: const Text('تلاش دوباره'))]));
      final all = snapshot.data ?? [];
      final weeks = all.map((e) => e.date).toSet().toList()..sort((a,b) => b.compareTo(a));
      final selectedWeek = weeks.contains(week) ? week : weeks.firstOrNull;
      final entries = section == 'boxoffice' ? all.where((e) => e.date == selectedWeek).toList() : [...all];
      if(section == 'boxoffice') entries.sort((a,b) => (a.rank ?? 100).compareTo(b.rank ?? 100));
      if(section == 'calendar') entries.sort((a,b) => a.date.compareTo(b.date));
      return ListView(padding: const EdgeInsets.fromLTRB(20,12,20,36),children: [
        CinemaHeader(section: section,count: entries.length),
        if(widget.store.localPreview) const Padding(padding: EdgeInsets.only(top: 12),child: Text('پیش‌نمایش محلی • داده‌ها از محتوای ثبت‌شده در ادمین همین مرورگر می‌آیند.',
          style: TextStyle(color: FilmcaseTheme.muted,fontSize: 11))),
        const SizedBox(height: 24),
        if(entries.isEmpty) Container(padding: const EdgeInsets.all(32),decoration: BoxDecoration(color: FilmcaseTheme.card,borderRadius: BorderRadius.circular(18)),
          child: Column(children: [Icon(iconFor(section),size: 54,color: FilmcaseTheme.muted),const SizedBox(height: 16),
            const Text('هنوز محتوایی منتشر نشده است.',style: TextStyle(fontWeight: FontWeight.w900,fontSize: 20)),
            const SizedBox(height: 8),const Text('بعد از انتشار در ادمین، این بخش به‌روزرسانی می‌شود.',style: TextStyle(color: FilmcaseTheme.muted)),
            const SizedBox(height: 16),TextButton(onPressed: () => openCinemaSource(context,CinemaSection.sources[section]!),child: const Text('مشاهدهٔ منبع در IMDb')),
          ])),
        if(section == 'boxoffice' && entries.isNotEmpty) ...[
          Wrap(spacing: 16,runSpacing: 12,crossAxisAlignment: WrapCrossAlignment.center,children: [
            const Text('هفتهٔ گزارش',style: TextStyle(color: FilmcaseTheme.muted)),DropdownButton<String>(value: selectedWeek,
              items: weeks.map((v) => DropdownMenuItem(value: v,child: Text(CinemaDate.both(v)))).toList(),onChanged: (v) => setState(() => week = v)),
            Chip(label: Text('مجموع آثار این فهرست: ${grouped(entries.fold<int>(0,(sum,e) => sum+(e.gross ?? 0)))} دلار')),
          ]),const SizedBox(height: 16),
          for(final entry in entries) Padding(padding: const EdgeInsets.only(bottom: 12),child: BoxOfficeCard(entry: entry,
            maximum: entries.fold<int>(1,(max,e) => (e.gross ?? 0)>max ? e.gross! : max),tv: widget.tv)),
        ],
        if(section == 'calendar') ...[
          for(final entry in entries) Padding(padding: const EdgeInsets.only(bottom: 14),child: ReleaseCard(entry: entry,tv: widget.tv)),
        ],
        if(section == 'news' && entries.isNotEmpty) ...[
          NewsCard(entry: entries.first,featured: true,tv: widget.tv),const SizedBox(height: 16),
          LayoutBuilder(builder: (_,box) {
            final columns = box.maxWidth > 750 ? 3 : box.maxWidth > 500 ? 2 : 1;
            final width = (box.maxWidth-(columns-1)*16)/columns;
            return Wrap(spacing: 16,runSpacing: 16,children: entries.skip(1).map((e) => SizedBox(width: width,child: NewsCard(entry: e,tv: widget.tv))).toList());
          }),
        ],
        const SizedBox(height: 20),TextButton.icon(onPressed: () => openCinemaSource(context,CinemaSection.sources[section]!),
          icon: const Icon(Icons.open_in_new,size: 16),label: const Text('مشاهدهٔ صفحهٔ مرجع IMDb')),
      ]);
    })),
  ]))));
}
class CinemaHeader extends StatelessWidget {
  final String section;
  final int count;
  const CinemaHeader({super.key,required this.section,required this.count});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(24),decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
    gradient: LinearGradient(begin: Alignment.topRight,end: Alignment.bottomLeft,colors: [section == 'boxoffice' ? const Color(0xFF623119) : section == 'calendar' ? const Color(0xFF263552) : const Color(0xFF352C45),FilmcaseTheme.card])),
    child: Row(spacing: 16,children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      Text(CinemaSection.names[section]!,style: const TextStyle(color: FilmcaseTheme.orange,fontWeight: FontWeight.w800,fontSize: 12)),const SizedBox(height: 12),
      Text(switch(section) {'boxoffice'=>'رقابت روی پرده','calendar'=>'منتظر کدام داستانی؟',_=>'پشت قاب سینما'},style: const TextStyle(fontSize: 30,fontWeight: FontWeight.w900,height: 1.3)),
      const SizedBox(height: 10),Text(switch(section) {'boxoffice'=>'فروش آخر هفته، رتبه‌ها و جابه‌جایی‌ها','calendar'=>'زمان اکران و پخش، در یک نگاه',_=>'خبرها و روایت‌های تازهٔ دنیای فیلم'},
        style: const TextStyle(color: FilmcaseTheme.muted,fontSize: 13)),const SizedBox(height: 12),
      Text('${Fa.number(count)} ${section == 'news' ? 'خبر' : 'اثر'}',style: const TextStyle(fontSize: 12)),
    ])),if(MediaQuery.sizeOf(context).width>500) Icon(iconFor(section),size: 92,color: const Color(0x55FF6A00)),
  ]));
}
class CinemaImage extends StatelessWidget {
  final CinemaEntry entry;
  final double ratio;
  const CinemaImage({super.key,required this.entry,this.ratio = 16/9});
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(14),child: AspectRatio(aspectRatio: ratio,child: Container(
    decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topRight,end: Alignment.bottomLeft,colors: [Color(0xFF513020),FilmcaseTheme.card])),
    child: entry.image.isEmpty ? Icon(iconFor(entry.kind),size: 44,color: FilmcaseTheme.orange) : Image.network(entry.image,fit: BoxFit.cover,
      errorBuilder: (_,e,s) => Icon(iconFor(entry.kind),size: 44,color: FilmcaseTheme.orange)))));
}
class BoxOfficeCard extends StatelessWidget {
  final CinemaEntry entry;
  final int maximum;
  final bool tv;
  const BoxOfficeCard({super.key,required this.entry,required this.maximum,this.tv = false});
  @override
  Widget build(BuildContext context) => FocusCard(tv: tv,onTap: () => openCinemaSource(context,entry.source),child: Container(color: FilmcaseTheme.card,padding: const EdgeInsets.all(16),child: Row(spacing: 14,children: [
    Text(Fa.number(entry.rank ?? '—'),style: const TextStyle(fontSize: 38,fontWeight: FontWeight.w900,color: FilmcaseTheme.orange)),
    if(MediaQuery.sizeOf(context).width>400) SizedBox(width: 70,child: CinemaImage(entry: entry,ratio: 2/3)),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      Text(entry.title,style: const TextStyle(fontSize: 19,fontWeight: FontWeight.w900)),const SizedBox(height: 6),
      Text('${grouped(entry.gross ?? 0)} دلار',style: const TextStyle(fontSize: 16)),const SizedBox(height: 10),
      LinearProgressIndicator(value: ((entry.gross ?? 0)/maximum).clamp(0,1),minHeight: 4,borderRadius: BorderRadius.circular(4),color: FilmcaseTheme.orange,backgroundColor: FilmcaseTheme.secondary),
      const SizedBox(height: 8),Text(entry.region.isEmpty ? 'بازار مشخص نشده' : entry.region,style: const TextStyle(fontSize: 11,color: FilmcaseTheme.muted)),
    ])),
    if(entry.previous != null) Column(children: [Icon(entry.previous! > (entry.rank ?? 0) ? Icons.arrow_upward : entry.previous == entry.rank ? Icons.remove : Icons.arrow_downward,
      color: FilmcaseTheme.orange,size: 18),Text(Fa.number((entry.previous!-(entry.rank ?? 0)).abs()),style: const TextStyle(fontSize: 12))]),
  ])));
}
class ReleaseCard extends StatelessWidget {
  final CinemaEntry entry;
  final bool tv;
  const ReleaseCard({super.key,required this.entry,this.tv = false});
  @override
  Widget build(BuildContext context) => FocusCard(tv: tv,onTap: () => openCinemaSource(context,entry.source),child: Container(color: FilmcaseTheme.card,padding: const EdgeInsets.all(16),
    child: Row(spacing: 16,children: [
      Container(width: 64,padding: const EdgeInsets.all(8),decoration: BoxDecoration(color: FilmcaseTheme.secondary,borderRadius: BorderRadius.circular(14)),child: Column(children: [
        const Icon(Icons.calendar_today,size: 18,color: FilmcaseTheme.orange),const SizedBox(height: 6),
        Text(CinemaDate.jalali(entry.date).split(' ').first,style: const TextStyle(fontSize: 24,fontWeight: FontWeight.w900)),
        Text(CinemaDate.jalali(entry.date).split(' ').skip(1).join(' '),style: const TextStyle(fontSize: 10,color: FilmcaseTheme.muted)),
      ])),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [Text(entry.title,style: const TextStyle(fontSize: 20,fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),Text(entry.summary,maxLines: 2,overflow: TextOverflow.ellipsis,style: const TextStyle(color: FilmcaseTheme.muted,fontSize: 12)),
        if(entry.region.isNotEmpty) Chip(label: Text(entry.region)),Text('${Fa.number(entry.date)} میلادی • احتمال تغییر اکران',style: TextStyle(fontSize: 10,color: FilmcaseTheme.muted)),
      ])),if(MediaQuery.sizeOf(context).width>550) SizedBox(width: 90,child: CinemaImage(entry: entry,ratio: 2/3)),
    ])));
}
class NewsCard extends StatelessWidget {
  final CinemaEntry entry;
  final bool featured,tv;
  const NewsCard({super.key,required this.entry,this.featured = false,this.tv = false});
  @override
  Widget build(BuildContext context) => FocusCard(tv: tv,onTap: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => NewsDetail(entry: entry))),
    child: Container(color: FilmcaseTheme.card,child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      SizedBox(height: featured ? 250 : 170,width: double.infinity,child: CinemaImage(entry: entry)),
      Padding(padding: const EdgeInsets.all(18),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
        if(entry.region.isNotEmpty) Text(entry.region,style: const TextStyle(color: FilmcaseTheme.orange,fontSize: 11,fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),Text(entry.title,maxLines: 3,overflow: TextOverflow.ellipsis,style: TextStyle(fontSize: featured ? 26 : 19,fontWeight: FontWeight.w900,height: 1.5)),
        const SizedBox(height: 10),Text(entry.summary,maxLines: 3,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 12,color: FilmcaseTheme.muted,height: 1.8)),
        const SizedBox(height: 14),Text(CinemaDate.both(entry.date),style: const TextStyle(color: FilmcaseTheme.muted,fontSize: 11)),
      ])),
    ])));
}
class NewsDetail extends StatelessWidget {
  final CinemaEntry entry;
  const NewsDetail({super.key,required this.entry});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('اخبار سینما')),body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
    child: ListView(padding: const EdgeInsets.all(20),children: [CinemaImage(entry: entry),const SizedBox(height: 24),
      Text(entry.title,style: const TextStyle(fontSize: 30,fontWeight: FontWeight.w900)),const SizedBox(height: 12),
      Text('${entry.region} • ${CinemaDate.both(entry.date)}',style: const TextStyle(color: FilmcaseTheme.orange)),const SizedBox(height: 20),
      Text(entry.summary,style: const TextStyle(fontSize: 16,height: 2,color: FilmcaseTheme.muted)),const SizedBox(height: 24),
      FilledButton.icon(onPressed: () => openCinemaSource(context,entry.source),icon: const Icon(Icons.open_in_new,size: 18),label: const Text('خواندن در منبع اصلی')),
    ]))));
}
