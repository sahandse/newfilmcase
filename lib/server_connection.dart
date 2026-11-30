import 'package:flutter/material.dart';
import 'store.dart';
class ServerConnectionScreen extends StatefulWidget {
 final FilmcaseStore store;
 const ServerConnectionScreen({super.key,required this.store});
 @override State<ServerConnectionScreen> createState()=>_ServerConnectionScreenState();
}
class _ServerConnectionScreenState extends State<ServerConnectionScreen>{
 final input=TextEditingController();bool busy=false;String? error;
 @override void dispose(){input.dispose();super.dispose();}
 Future<void> connect()async{setState((){busy=true;error=null;});try{await widget.store.auth.setEndpoint(input.text);await widget.store.load();if(widget.store.error!=null)throw Exception(widget.store.error);if(mounted)Navigator.pop(context);}catch(_){if(mounted)setState(()=>error='اتصال انجام نشد. دامنه و نصب Laravel را بررسی کنید.');}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('اتصال به سرور فیلم کیس')),body:ListView(padding:const EdgeInsets.all(24),children:[const Text('نشانی دامنه‌ای را وارد کنید که بستهٔ Laravel روی آن نصب شده است.'),const SizedBox(height:16),TextField(controller:input,textDirection:TextDirection.ltr,keyboardType:TextInputType.url,decoration:const InputDecoration(labelText:'نشانی سرور',hintText:'https://filmcase.ir')),if(error!=null)Padding(padding:const EdgeInsets.all(12),child:Text(error!)),const SizedBox(height:16),FilledButton(onPressed:busy?null:connect,child:Text(busy?'در حال اتصال…':'ذخیره و دریافت اطلاعات')),const SizedBox(height:16),Text('سرور فعلی: ${widget.store.auth.configured?widget.store.auth.apiBase:'پیش‌نمایش محلی'}'),const Text('با تغییر سرور، ورود قبلی پاک می‌شود. کلیدهای OMDb و Upera فقط در سرور نگهداری می‌شوند.') ]));
}
