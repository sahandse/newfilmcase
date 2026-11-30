import 'package:flutter/material.dart';
import 'editorial.dart';
import 'store.dart';
import 'auth_screens.dart';
import 'components.dart';
import 'theme.dart';
import 'fa.dart';
import 'cinema_date.dart';

class AdminScreen extends StatefulWidget {
  final FilmcaseStore store;
  const AdminScreen({super.key,required this.store});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}
class _AdminScreenState extends State<AdminScreen> {
  String section = 'boxoffice';
  late Future<List<CinemaEntry>> pending;
  EditorialStore get editorial => widget.store.editorial;
  @override
  void initState() {super.initState();pending = editorial.fetch(section,admin: true);}
  void reload() => setState(() {pending = editorial.fetch(section,admin: true);});
  Future<void> edit([CinemaEntry? entry]) async {
    final saved = await Navigator.push<bool>(context,MaterialPageRoute<bool>(builder: (_) => EditorialEditor(store: editorial,kind: section,entry: entry)));
    if(saved == true && mounted) reload();
  }
  Future<void> remove(CinemaEntry entry) async {
    final yes = await showDialog<bool>(context: context,builder: (context) => AlertDialog(title: const Text('حذف محتوا؟'),
      content: Text(entry.title),actions: [TextButton(onPressed: () => Navigator.pop(context,false),child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(context,true),child: const Text('حذف'))]));
    if(yes != true) return;
    try {await editorial.delete(entry);if(mounted) reload();} catch(e) {if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));}
  }
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.store.auth,builder: (_,child) {
    final auth = widget.store.auth;
    if(!editorial.localPreview && auth.user?.isAdmin != true) return Scaffold(appBar: AppBar(title: const Text('مدیریت فیلم کیس')),body: Center(child: Column(mainAxisSize: MainAxisSize.min,children: [
      const Icon(Icons.admin_panel_settings_outlined,size: 64,color: FilmcaseTheme.orange),const SizedBox(height: 16),
      const Text('این بخش به حساب مدیر نیاز دارد.'),const SizedBox(height: 16),
      FilledButton(onPressed: () async {await Navigator.push(context,MaterialPageRoute<void>(builder: (_) => LoginScreen(auth: auth)));if(mounted) reload();},child: const Text('ورود مدیر')),
    ])));
    return Scaffold(body: SafeArea(child: LayoutBuilder(builder: (context,box) {
      final wide = box.maxWidth > 850;
      Widget menu() => Column(crossAxisAlignment: CrossAxisAlignment.stretch,children: [
        const Padding(padding: EdgeInsets.all(24),child: Brand()),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 24),child: Text('اتاق تحریریه',style: TextStyle(color: FilmcaseTheme.muted,fontSize: 12))),
        const SizedBox(height: 24),for(final e in CinemaSection.names.entries) Padding(padding: const EdgeInsets.fromLTRB(12,0,12,8),child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),selected: section == e.key,selectedTileColor: FilmcaseTheme.secondary,
          selectedColor: FilmcaseTheme.orange,leading: Icon(iconFor(e.key)),title: Text(e.value),onTap: () {setState(() => section = e.key);reload();})),
        const Spacer(),const Padding(padding: EdgeInsets.all(24),child: Text('فیلم کیس • مدیریت محتوا',style: TextStyle(color: FilmcaseTheme.muted,fontSize: 12))),
      ]);
      return Row(children: [if(wide) SizedBox(width: 230,child: Material(color: FilmcaseTheme.card,child: menu())),
        Expanded(child: Padding(padding: EdgeInsets.all(wide ? 32 : 16),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
          if(!wide) SingleChildScrollView(scrollDirection: Axis.horizontal,child: Row(spacing: 8,children: CinemaSection.names.entries.map((e) => ChoiceChip(
            label: Text(e.value),selected: section == e.key,onSelected: (_) {setState(() => section = e.key);reload();})).toList())),
          const SizedBox(height: 12),Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
            Text(CinemaSection.names[section]!,style: const TextStyle(fontSize: 28,fontWeight: FontWeight.w900)),
            const Text('محتوای دقیق، روایت ساده',style: TextStyle(color: FilmcaseTheme.muted)),
          ])),FilledButton.icon(onPressed: edit,icon: const Icon(Icons.add),label: const Text('افزودن'))]),
          const SizedBox(height: 20),
          if(editorial.localPreview) Container(width: double.infinity,padding: const EdgeInsets.all(14),decoration: BoxDecoration(color: FilmcaseTheme.secondary,borderRadius: BorderRadius.circular(12)),
            child: const Text('پیش‌نمایش محلی ادمین • تغییرات فقط در همین مرورگر ذخیره می‌شوند. پس از اتصال سرور، ورود مدیر و انتشار واقعی فعال می‌شود.',style: TextStyle(fontSize: 12,color: FilmcaseTheme.muted))),
          const SizedBox(height: 20),Expanded(child: FutureBuilder<List<CinemaEntry>>(future: pending,builder: (context,snapshot) {
            if(snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if(snapshot.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min,children: [Text('${snapshot.error}'),TextButton(onPressed: reload,child: const Text('تلاش دوباره'))]));
            final items = snapshot.data ?? [];
            if(items.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min,children: [
              Icon(iconFor(section),size: 72,color: FilmcaseTheme.orange),const SizedBox(height: 16),const Text('اولین محتوا را اضافه کنید',style: TextStyle(fontSize: 22,fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),const Text('عنوان، تصویر، تاریخ و منبع را ثبت کنید.',style: TextStyle(color: FilmcaseTheme.muted)),
              const SizedBox(height: 20),FilledButton(onPressed: edit,child: const Text('ساخت محتوا')),
            ]));
            return ListView.separated(itemCount: items.length,separatorBuilder: (_,i) => const SizedBox(height: 10),itemBuilder: (_,i) {
              final item = items[i];
              return Material(color: FilmcaseTheme.card,borderRadius: BorderRadius.circular(14),child: ListTile(
                contentPadding: const EdgeInsets.all(12),leading: CircleAvatar(backgroundColor: FilmcaseTheme.secondary,child: Icon(iconFor(section),color: FilmcaseTheme.orange)),
                title: Text(item.title,style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${item.status == 'published' ? 'منتشرشده' : 'پیش‌نویس'} • ${CinemaDate.both(item.date)}',style: const TextStyle(color: FilmcaseTheme.muted,fontSize: 12)),
                onTap: () => edit(item),trailing: IconButton(tooltip: 'حذف',onPressed: () => remove(item),icon: const Icon(Icons.delete_outline)),
              ));
            });
          })),
        ]))),
      ]);
    })));
  });
}
IconData iconFor(String section) => switch(section) {'boxoffice'=>Icons.bar_chart_rounded,'calendar'=>Icons.calendar_month_outlined,_=>Icons.newspaper_outlined};

class EditorialEditor extends StatefulWidget {
  final EditorialStore store;
  final String kind;
  final CinemaEntry? entry;
  const EditorialEditor({super.key,required this.store,required this.kind,this.entry});
  @override
  State<EditorialEditor> createState() => _EditorialEditorState();
}
class _EditorialEditorState extends State<EditorialEditor> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.entry?.title);
  late final summary = TextEditingController(text: widget.entry?.summary);
  late final source = TextEditingController(text: widget.entry?.source ?? CinemaSection.sources[widget.kind]);
  late final image = TextEditingController(text: widget.entry?.image);
  late final date = TextEditingController(text: widget.entry?.date);
  late final region = TextEditingController(text: widget.entry?.region);
  late final rank = TextEditingController(text: widget.entry?.rank?.toString());
  late final gross = TextEditingController(text: widget.entry?.gross?.toString());
  late final previous = TextEditingController(text: widget.entry?.previous?.toString());
  bool busy = false;
  String? error;
  @override
  void dispose() {for(final c in [title,summary,source,image,date,region,rank,gross,previous]) {c.dispose();}super.dispose();}
  String? https(String? value,{bool optional = false}) {
    if(optional && (value == null || value.isEmpty)) return null;
    final u = Uri.tryParse(value ?? '');
    return u?.scheme == 'https' && u!.host.isNotEmpty ? null : 'آدرس HTTPS معتبر وارد کنید.';
  }
  String? validDate(String? text) {
    final value = Fa.latin(text ?? '');
    if(value.isEmpty && widget.kind == 'news') return null;
    final d = DateTime.tryParse(value);
    return RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) && d != null && d.toIso8601String().startsWith(value) ? null : 'تاریخ میلادی YYYY-MM-DD وارد کنید.';
  }
  Future<void> save(String status) async {
    if(!form.currentState!.validate()) return;
    setState(() {busy = true;error = null;});
    final entry = CinemaEntry(id: widget.entry?.id ?? '',kind: widget.kind,title: title.text.trim(),summary: summary.text.trim(),
      source: source.text.trim(),image: image.text.trim(),date: Fa.latin(date.text.trim()),region: region.text.trim(),status: status,
      rank: int.tryParse(Fa.latin(rank.text)),gross: int.tryParse(Fa.latin(gross.text)),previous: int.tryParse(Fa.latin(previous.text)),revision: widget.entry?.revision ?? 0);
    try {await widget.store.save(entry);if(mounted) Navigator.pop(context,true);} catch(e) {if(mounted) setState(() => error = '$e');}
    finally {if(mounted) setState(() => busy = false);}
  }
  Widget field(String label,TextEditingController controller,{int lines = 1,String? Function(String?)? validator,bool ltr = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 16),child: TextFormField(controller: controller,maxLines: lines,textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
      validator: validator,decoration: InputDecoration(labelText: label),onChanged: (_) => setState(() {})));
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text('${widget.entry == null ? 'افزودن' : 'ویرایش'} ${CinemaSection.names[widget.kind]}')),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100),child: Form(key: form,child: ListView(key: const ValueKey('editor-scroll'),padding: const EdgeInsets.all(24),children: [
      const Text('جزئیات محتوا',style: TextStyle(fontSize: 28,fontWeight: FontWeight.w900)),const SizedBox(height: 20),
      field('عنوان فارسی',title,validator: (v) => v == null || v.trim().isEmpty ? 'عنوان لازم است.' : null),
      field('خلاصهٔ فارسی و تألیفی',summary,lines: 4),field('لینک منبع',source,ltr: true,validator: https),
      field('لینک تصویر مجاز',image,ltr: true,validator: (v) => https(v,optional: true)),
      field(widget.kind == 'boxoffice' ? 'تاریخ هفتهٔ گزارش (میلادی)' : 'تاریخ انتشار (میلادی)',date,ltr: true,validator: validDate),
      Padding(padding: const EdgeInsets.only(bottom: 16),child: Text('تاریخ ایرانی: ${CinemaDate.jalali(Fa.latin(date.text))}',style: const TextStyle(color: FilmcaseTheme.orange))),
      field(widget.kind == 'calendar' ? 'کشور / سرویس پخش' : 'بازار فروش / نام رسانه',region),
      if(widget.kind == 'boxoffice') ...[
        field('رتبه',rank,ltr: true,validator: (v) {final n = int.tryParse(Fa.latin(v ?? ''));return n != null && n > 0 && n <= 100 ? null : 'رتبهٔ ۱ تا ۱۰۰ لازم است.';}),
        field('فروش آخر هفته به دلار',gross,ltr: true,validator: (v) {final n = int.tryParse(Fa.latin(v ?? ''));return n != null && n >= 0 ? null : 'مبلغ معتبر لازم است.';}),
        field('رتبهٔ قبلی (اختیاری)',previous,ltr: true,validator: (v) {if(v == null || v.isEmpty) return null;final n = int.tryParse(Fa.latin(v));return n != null && n > 0 && n <= 100 ? null : 'رتبهٔ قبلی معتبر نیست.';}),
      ],
      const SizedBox(height: 8),const Text('پیش‌نمایش کارت',style: TextStyle(fontWeight: FontWeight.w900,fontSize: 18)),const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(20),decoration: BoxDecoration(color: FilmcaseTheme.card,borderRadius: BorderRadius.circular(18)),child: Row(spacing: 16,children: [
        Container(width: 68,height: 96,decoration: BoxDecoration(color: FilmcaseTheme.secondary,borderRadius: BorderRadius.circular(12)),child:
          image.text.startsWith('https://') ? ClipRRect(borderRadius: BorderRadius.circular(12),child: Image.network(image.text,fit: BoxFit.cover,errorBuilder: (_,e,s) => Icon(iconFor(widget.kind),color: FilmcaseTheme.orange))) : Icon(iconFor(widget.kind),color: FilmcaseTheme.orange)),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [Text(title.text.isEmpty ? 'عنوان محتوا' : title.text,style: const TextStyle(fontSize: 22,fontWeight: FontWeight.w900)),
          Text(summary.text,maxLines: 3,overflow: TextOverflow.ellipsis,style: const TextStyle(color: FilmcaseTheme.muted)),Text(CinemaDate.both(Fa.latin(date.text)),style: const TextStyle(color: FilmcaseTheme.orange))])),
      ])),const SizedBox(height: 20),
      if(error != null) Padding(padding: const EdgeInsets.only(bottom: 16),child: Text(error!,style: const TextStyle(color: Colors.redAccent))),
      Wrap(spacing: 10,runSpacing: 10,children: [FilledButton.icon(onPressed: busy ? null : () => save('published'),icon: const Icon(Icons.publish),
        label: Text(widget.store.localPreview ? 'انتشار در پیش‌نمایش محلی' : 'انتشار محتوا')),
        TextButton(onPressed: busy ? null : () => save('draft'),child: const Text('ذخیرهٔ پیش‌نویس'))]),
    ])))));
}
