import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'fa.dart';
import 'theme.dart';

class PlayerScreen extends StatefulWidget {
  final Map<String,Uri> sources;
  /// Language label -> SRT text supplied by the content API.
  final Map<String,String> captions;
  final String title;
  final VoidCallback? next;
  final Duration? introEnd;
  const PlayerScreen({super.key,required this.sources,required this.title,this.next,this.introEnd,this.captions = const {}});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}
class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? controller;
  late final sources = Map<String,Uri>.of(widget.sources);
  String? quality,error,caption;
  double speed = 1;
  int generation = 0;
  Future<void> load(String key) async {
    final token = ++generation;
    final position = controller?.value.position ?? Duration.zero;
    final wasPlaying = controller?.value.isPlaying ?? true;
    final old = controller;
    setState(() {controller = null;quality = key;error = null;});
    await old?.dispose();
    if(!mounted || token != generation) return;
    final fresh = VideoPlayerController.networkUrl(sources[key]!,closedCaptionFile:
      caption == null ? null : Future.value(SubRipCaptionFile(widget.captions[caption]!)));
    try {
      await fresh.initialize();
      if(!mounted || token != generation) {await fresh.dispose();return;}
      await fresh.seekTo(position > fresh.value.duration ? Duration.zero : position);
      await fresh.setPlaybackSpeed(speed);
      if(!mounted || token != generation) {await fresh.dispose();return;}
      if(wasPlaying) await fresh.play();
      if(!mounted || token != generation) {await fresh.dispose();return;}
      setState(() => controller = fresh);
    } catch (_) {
      await fresh.dispose();
      if(mounted && token == generation) setState(() => error = 'پخش ویدیو ممکن نشد. اتصال یا منبع را بررسی کنید.');
    }
  }
  Future<void> chooseSource() async {
    final input = TextEditingController();
    final value = await showDialog<String>(context: context,builder: (context) => AlertDialog(
      title: const Text('آزمایش پخش'),content: TextField(controller: input,textDirection: TextDirection.ltr,
        decoration: const InputDecoration(hintText: 'https://…/video.mp4')),
      actions: [TextButton(onPressed: () => Navigator.pop(context),child: const Text('انصراف')),
        FilledButton(onPressed: () => Navigator.pop(context,input.text.trim()),child: const Text('پخش'))]));
    // Dispose after the dialog route has finished its exit animation.
    Future<void>.delayed(const Duration(seconds: 1),input.dispose);
    if(!mounted || value == null) return;
    final uri = Uri.tryParse(value);
    if(uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لینک معتبر HTTPS وارد کنید.')));return;
    }
    sources['منبع آزمایشی'] = uri;
    await load('منبع آزمایشی');
  }
  @override
  void initState() {super.initState();if(sources.isNotEmpty) load(sources.keys.first);}
  @override
  void dispose() {generation++;controller?.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(backgroundColor: Colors.black,appBar: AppBar(title: Text(widget.title),actions: [
      IconButton(tooltip: 'آزمایش لینک ویدیو',onPressed: chooseSource,icon: const Icon(Icons.link)),
    ]),body: SafeArea(child: Column(children: [Expanded(child: Center(child:
      sources.isEmpty ? Column(mainAxisSize: MainAxisSize.min,children: [
        const Icon(Icons.play_circle_outline,size: 64,color: FilmcaseTheme.orange),const SizedBox(height: 16),
        const Text('برای این اثر نمونه، منبع ویدیو ثبت نشده است.'),const SizedBox(height: 12),
        TextButton(onPressed: chooseSource,child: const Text('آزمایش با لینک ویدیوی خودتان')),
      ]) : error != null ? Column(mainAxisSize: MainAxisSize.min,children: [Text(error!),
        FilledButton(onPressed: () => load(quality!),child: const Text('تلاش دوباره'))]) :
      c == null ? const CircularProgressIndicator() : Stack(alignment: Alignment.bottomCenter,children: [
        AspectRatio(aspectRatio: c.value.aspectRatio,child: VideoPlayer(c)),
        ValueListenableBuilder<VideoPlayerValue>(valueListenable: c,builder: (_,v,child) => Padding(
          padding: const EdgeInsets.all(16),child: ClosedCaption(text: caption == null ? '' : v.caption.text))),
      ]))),
      if(c != null) VideoProgressIndicator(c,allowScrubbing: true,padding: const EdgeInsets.all(16)),
      Padding(padding: const EdgeInsets.all(12),child: Wrap(spacing: 10,runSpacing: 8,alignment: WrapAlignment.center,children: [
        IconButton(tooltip: 'ده ثانیه عقب',onPressed: c == null ? null : () => c.seekTo(Duration(milliseconds:
          (c.value.position.inMilliseconds-10000).clamp(0,c.value.duration.inMilliseconds).toInt())),icon: const Icon(Icons.replay_10)),
        if(c != null) ValueListenableBuilder<VideoPlayerValue>(valueListenable: c,builder: (_,v,child) => IconButton(
          tooltip: v.isPlaying ? 'توقف' : 'پخش',onPressed: () => v.isPlaying ? c.pause() : c.play(),icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow)))
        else const IconButton(onPressed: null,icon: Icon(Icons.play_arrow)),
        PopupMenuButton<double>(tooltip: 'سرعت پخش',enabled: c != null,onSelected: (v) async {speed = v;await c!.setPlaybackSpeed(v);if(mounted) setState(() {});},
          itemBuilder: (_) => [.5,1.0,1.25,1.5,2.0].map((v) => PopupMenuItem(value: v,child: Text('${Fa.number(v)} ×'))).toList(),
          child: Padding(padding: const EdgeInsets.all(12),child: Text('سرعت ${Fa.number(speed)}×'))),
        PopupMenuButton<String>(tooltip: 'کیفیت',enabled: sources.isNotEmpty,onSelected: load,
          itemBuilder: (_) => sources.keys.map((k) => PopupMenuItem(value: k,child: Text(k))).toList(),
          child: Padding(padding: const EdgeInsets.all(12),child: Text(quality ?? 'کیفیت'))),
        PopupMenuButton<String>(tooltip: 'زیرنویس',enabled: c != null && widget.captions.isNotEmpty,
          onSelected: (value) {caption = value.isEmpty ? null : value;load(quality!);},
          itemBuilder: (_) => ['',...widget.captions.keys].map((v) => PopupMenuItem(value: v,child: Text(v.isEmpty ? 'خاموش' : v))).toList(),
          child: const Padding(padding: EdgeInsets.all(12),child: Text('زیرنویس'))),
        if(widget.introEnd != null) TextButton(onPressed: c == null ? null : () => c.seekTo(
          widget.introEnd! > c.value.duration ? c.value.duration : widget.introEnd!),child: const Text('رد تیتراژ')),
        if(widget.next != null) TextButton(onPressed: widget.next,child: const Text('قسمت بعدی')),
      ])),
      if(widget.captions.isEmpty) const Padding(padding: EdgeInsets.only(bottom: 12),child: Text('زیرنویس ثبت نشده است.',style: TextStyle(color: FilmcaseTheme.muted,fontSize: 11))),
    ])));
  }
}
