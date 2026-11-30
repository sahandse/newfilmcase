import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'auth.dart';
import 'fa.dart';
import 'components.dart';
import 'theme.dart';

class LoginScreen extends StatefulWidget {
  final AuthClient auth;
  final bool tv;
  const LoginScreen({super.key,required this.auth,this.tv = false});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final target = TextEditingController(),code = TextEditingController();
  String channel = 'sms';
  String? challenge,error;
  DateTime? resendAt;
  bool busy = false;
  Future<void> run(Future<void> Function() work) async {
    if(busy) return;
    setState(() {busy = true;error = null;});
    try {await work();} catch(e) {if(mounted) setState(() => error = '$e');}
    finally {if(mounted) setState(() => busy = false);}
  }
  Future<void> submit() => run(() async {
    if(challenge == null) {
      final value = channel == 'sms' ? Fa.latin(target.text.trim()) : target.text.trim();
      if(channel == 'sms' && !RegExp(r'^09[0-9]{9}$').hasMatch(value)) throw const AuthFailure('شماره همراه معتبر وارد کنید.');
      if(channel == 'email' && !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)) throw const AuthFailure('ایمیل معتبر وارد کنید.');
      final result = await widget.auth.requestOtp(channel,value);
      if(mounted) setState(() {challenge = '${result['id']}';resendAt = DateTime.now().add(const Duration(seconds: 60));});
    } else {
      await widget.auth.verifyOtp(challenge!,Fa.latin(code.text.trim()));
      if(mounted) Navigator.pop(context);
    }
  });
  Future<void> external(bool qr) => run(() async {
    final flow = qr ? await widget.auth.createDevice() : await widget.auth.startGoogle();
    if(!mounted) return;
    await Navigator.push(context,MaterialPageRoute<void>(builder: (_) => LoginFlowScreen(auth: widget.auth,flow: flow,qr: qr)));
    if(mounted && widget.auth.user != null) Navigator.pop(context);
  });
  @override
  void dispose() {target.dispose();code.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('ورود به فیلم کیس')),
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24),child: SizedBox(width: widget.tv ? 560 : 380,child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,children: [
        const Brand(),const SizedBox(height: 18),const Text('داستان از اینجا شروع می‌شود',style: TextStyle(fontSize: 26,fontWeight: FontWeight.w900)),
        const SizedBox(height: 18),
        if(!widget.tv) OutlinedButton.icon(onPressed: busy || !widget.auth.configured ? null : () => external(false),
          icon: const Icon(Icons.account_circle_outlined),label: const Text('ورود با گوگل')),
        if(widget.tv) FilledButton.icon(onPressed: busy || !widget.auth.configured ? null : () => external(true),
          icon: const Icon(Icons.qr_code),label: const Text('ورود با اسکن QR در موبایل')),
        const SizedBox(height: 12),
        if(widget.tv) Wrap(spacing: 8,children: [
          for(final item in [('sms','پیامک'),('email','ایمیل')]) ChoiceChip(label: Text(item.$2),selected: channel == item.$1,
            onSelected: busy ? null : (_) => setState(() {channel = item.$1;challenge = null;error = null;target.clear();code.clear();})),
        ]),
        const SizedBox(height: 12),
        Text(challenge == null ? channel == 'sms' ? 'ورود با پیامک ملی‌پیامک' : 'ورود با کد یک‌بارمصرف ایمیل' : 'کد ارسال‌شده را وارد کنید.',
          style: const TextStyle(color: FilmcaseTheme.muted)),const SizedBox(height: 16),
        TextField(controller: challenge == null ? target : code,enabled: !busy,
          keyboardType: challenge != null || channel == 'sms' ? TextInputType.number : TextInputType.emailAddress,
          textDirection: TextDirection.ltr,autofillHints: challenge == null ? [channel == 'sms' ? AutofillHints.telephoneNumber : AutofillHints.email] : const [AutofillHints.oneTimeCode],
          onSubmitted: (_) => submit(),decoration: InputDecoration(labelText: challenge != null ? 'کد شش رقمی' : channel == 'sms' ? 'شماره همراه' : 'ایمیل')),
        const SizedBox(height: 16),FilledButton(onPressed: busy || !widget.auth.configured ? null : submit,
          child: Text(busy ? 'در حال انجام…' : challenge == null ? 'دریافت کد ورود' : 'ورود')),
        if(challenge != null) TextButton(onPressed: busy ? null : () {
          if(resendAt != null && DateTime.now().isBefore(resendAt!)) {setState(() => error = 'برای درخواست دوباره، یک دقیقه صبر کنید.');return;}
          setState(() {challenge = null;code.clear();error = null;});
        },child: const Text('تغییر شماره یا ارسال دوباره')),
        if(!widget.auth.configured) const Padding(padding: EdgeInsets.symmetric(vertical: 16),child: Text('سرویس ورود هنوز روی سرور تنظیم نشده است.',style: TextStyle(color: FilmcaseTheme.muted))),
        if(error != null) Padding(padding: const EdgeInsets.only(top: 12),child: Text(error!,style: const TextStyle(color: Colors.redAccent))),
      ])))));
}
class LoginFlowScreen extends StatefulWidget {
  final AuthClient auth;
  final Map<String,dynamic> flow;
  final bool qr;
  const LoginFlowScreen({super.key,required this.auth,required this.flow,required this.qr});
  @override
  State<LoginFlowScreen> createState() => _LoginFlowScreenState();
}
class _LoginFlowScreenState extends State<LoginFlowScreen> {
  Timer? timer;
  bool polling = false,expired = false;
  String? error;
  late final deadline = DateTime.now().add(Duration(seconds: (widget.flow['expires_in'] as num).toInt()));
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 3),(_) => poll());
    if(!widget.qr) WidgetsBinding.instance.addPostFrameCallback((_) => openBrowser());
  }
  Future<void> openBrowser() async {
    try {
      final uri = Uri.parse('${widget.flow['url']}');
      if(uri.scheme != 'https' || !await launchUrl(uri,mode: LaunchMode.externalApplication)) throw const AuthFailure('باز کردن مرورگر ممکن نشد.');
    } catch(e) {if(mounted) setState(() => error = '$e');}
  }
  Future<void> poll() async {
    if(polling || !mounted) return;
    if(DateTime.now().isAfter(deadline)) {timer?.cancel();setState(() => expired = true);return;}
    polling = true;
    try {
      final done = await widget.auth.poll('${widget.flow['id']}','${widget.flow['secret']}');
      if(done && mounted) {timer?.cancel();Navigator.pop(context);}
    } catch(e) {if(mounted) setState(() => error = '$e');}
    finally {polling = false;}
  }
  @override
  void dispose() {timer?.cancel();super.dispose();}
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.qr ? 'اتصال تلویزیون' : 'ورود با گوگل')),
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24),child: SizedBox(width: 480,child: Column(children: [
      if(widget.qr && !expired) ...[
        Container(color: Colors.white,padding: const EdgeInsets.all(12),child: QrImageView(data: '${widget.flow['url']}',size: 210,
          eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square,color: Colors.black),
          dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square,color: Colors.black))),
        const SizedBox(height: 12),const Text('با دوربین موبایل اسکن کنید، وارد شوید و اتصال تلویزیون را تأیید کنید.'),
        Text('کد دستگاه: ${widget.flow['user_code']}',textDirection: TextDirection.ltr,style: const TextStyle(fontSize: 28,fontWeight: FontWeight.w900,color: FilmcaseTheme.orange)),
        const Text('فقط اگر این کد روی تلویزیون خودتان است تأیید کنید.'),
      ] else if(!expired) ...[
        const Icon(Icons.account_circle_outlined,size: 64,color: FilmcaseTheme.orange),
        const SizedBox(height: 16),const Text('ورود را در مرورگر تکمیل کنید؛ سپس به برنامه برگردید.'),
        TextButton(onPressed: openBrowser,child: const Text('باز کردن دوبارهٔ مرورگر')),
      ],
      if(expired) const Text('مهلت ورود تمام شد. برگردید و دوباره تلاش کنید.')
      else const Padding(padding: EdgeInsets.all(16),child: LinearProgressIndicator()),
      if(error != null) Text(error!,style: const TextStyle(color: Colors.redAccent)),
    ])))));
}
class DeviceApprovalScreen extends StatefulWidget {
  final AuthClient auth;
  final String code;
  const DeviceApprovalScreen({super.key,required this.auth,required this.code});
  @override
  State<DeviceApprovalScreen> createState() => _DeviceApprovalScreenState();
}
class _DeviceApprovalScreenState extends State<DeviceApprovalScreen> {
  bool done = false,busy = false;
  String? error;
  Future<void> approve() async {
    setState(() {busy = true;error = null;});
    try {await widget.auth.approveDevice(widget.code);if(mounted) setState(() => done = true);}
    catch(e) {if(mounted) setState(() => error = '$e');}
    finally {if(mounted) setState(() => busy = false);}
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('تأیید اتصال تلویزیون')),
    body: Center(child: Padding(padding: const EdgeInsets.all(24),child: ListenableBuilder(listenable: widget.auth,builder: (_,child) => Column(
      mainAxisSize: MainAxisSize.min,children: [
        const Icon(Icons.tv,size: 64,color: FilmcaseTheme.orange),const SizedBox(height: 16),
        Text(widget.code,textDirection: TextDirection.ltr,style: const TextStyle(fontSize: 32,fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),Text(done ? 'تلویزیون متصل شد؛ می‌توانید این صفحه را ببندید.' : 'این کد باید روی تلویزیون خودتان دیده شود. اتصال به دستگاه دیگر، حساب شما را در اختیار آن قرار می‌دهد.'),
        const SizedBox(height: 16),
        if(!done) FilledButton(onPressed: busy ? null : widget.auth.user == null ? () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => LoginScreen(auth: widget.auth))) : approve,
          child: Text(widget.auth.user == null ? 'ورود برای اتصال' : busy ? 'در حال اتصال…' : 'تأیید ورود به این تلویزیون')),
        if(error != null) Text(error!,style: const TextStyle(color: Colors.redAccent)),
      ])))));
}
