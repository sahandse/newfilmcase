import 'package:flutter/material.dart';
import 'theme.dart';
import 'catalog.dart';
import 'components.dart';

class ExtraScreen extends StatelessWidget {
  final String title;
  const ExtraScreen(this.title,{super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)),
    body: ListView(padding: const EdgeInsets.all(20),children: [
      if(title == 'دسته‌ها') ...movies.map((m) => Padding(padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(height: 120,child: PosterCard(movie: m,ratio: 3,onTap: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => GenreScreen(m.genre))))))),
      if(title == 'جامعه') ...[
        const InfoCard('گفتگوی داغ','پایان «شب‌های سرد» را چطور دیدید؟'),
        const InfoCard('نقد برتر هفته','برای ثبت نقد وارد حساب خود شوید.'),
        const BadgeShelf(),
      ],
      if(title == 'پروفایل') ...[
        const CircleAvatar(radius: 40,backgroundColor: NarenjTheme.orange,child: Icon(Icons.person,size: 44)),
        const SizedBox(height: 20),const Center(child: Text('مهمان',style: TextStyle(fontSize: 24,fontWeight: FontWeight.w900))),
        FilledButton(onPressed: () => Navigator.push(context,MaterialPageRoute<void>(builder: (_) => const OtpScreen())),child: const Text('ورود به حساب')),
        const BadgeShelf(),
        ListTile(title: const Text('اشتراک'),leading: const Icon(Icons.workspace_premium),onTap: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => const ExtraScreen('اشتراک')))),
      ],
      if(title == 'اشتراک') ...[
        const InfoCard('تماشای بیشتر، تجربه بهتر','طرح دلخواه خود را انتخاب کنید.'),
        for(final plan in ['یک‌ماهه','سه‌ماهه','سالانه']) Card(child: Padding(padding: const EdgeInsets.all(20),child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,children: [Text(plan,style: const TextStyle(fontSize: 24,fontWeight: FontWeight.w900)),
          const Text('قیمت پس از اتصال به سرویس اشتراک نمایش داده می‌شود.'),const SizedBox(height: 12),
          const FilledButton(onPressed: null,child: Text('خرید — به‌زودی'))]))),
      ],
    ]));
}
class InfoCard extends StatelessWidget {
  final String title,body;
  const InfoCard(this.title,this.body,{super.key});
  @override
  Widget build(BuildContext context) => Card(color: NarenjTheme.card,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),child: Padding(
      padding: const EdgeInsets.all(18),child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
        Text(title,style: const TextStyle(fontWeight: FontWeight.w900,fontSize: 18)),const SizedBox(height: 8),
        Text(body,style: const TextStyle(color: NarenjTheme.muted,height: 1.8)),
      ])));
}
class BadgeShelf extends StatelessWidget {
  const BadgeShelf({super.key});
  @override
  Widget build(BuildContext context) => const InfoCard('بج‌های شما','🥉 تماشاگر   🥈 منتقد   🥇 همراه نارنج\nبرای کسب بج‌ها وارد شوید.');
}
class GenreScreen extends StatelessWidget {
  final String genre;
  const GenreScreen(this.genre,{super.key});
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(genre)),body: GridView.count(
    padding: const EdgeInsets.all(20),crossAxisCount: 2,childAspectRatio: 2/3,crossAxisSpacing: 12,mainAxisSpacing: 12,
    children: movies.where((m) => m.genre == genre).map((m) => PosterCard(movie: m)).toList()));
}
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}
class _OtpScreenState extends State<OtpScreen> {
  final phone = TextEditingController();
  String? error;
  @override
  void dispose() {phone.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('ورود به نارنج')),
    body: Center(child: SizedBox(width: 360,child: Padding(padding: const EdgeInsets.all(24),child: Column(
      mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.stretch,children: [
        const Text('خوش آمدید',style: TextStyle(fontSize: 32,fontWeight: FontWeight.w900)),
        const Text('شماره همراه خود را وارد کنید.'),const SizedBox(height: 24),
        TextField(controller: phone,keyboardType: TextInputType.phone,textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: 'شماره همراه',errorText: error,filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 16),FilledButton(onPressed: () => setState(() {
          error = RegExp(r'^09[0-9]{9}$').hasMatch(phone.text.trim())
            ? 'ارسال کد نیازمند اتصال سرویس پیامک است.' : 'شماره همراه معتبر وارد کنید.';
        }),child: const Text('دریافت کد ورود')),
      ])))));
}
