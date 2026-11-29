import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PlayerScreen extends StatefulWidget {
  final Map<String,Uri> sources;
  final String title;
  final VoidCallback? next;
  final Duration? introEnd;
  const PlayerScreen({super.key,required this.sources,required this.title,this.next,this.introEnd});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}
class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? controller;
  String? quality,error;
  int generation = 0;
  Future<void> load(String key) async {
    final token = ++generation;
    final position = controller?.value.position ?? Duration.zero;
    final old = controller;
    setState(() {controller = null;quality = key;error = null;});
    await old?.dispose();
    final fresh = VideoPlayerController.networkUrl(widget.sources[key]!);
    try {
      await fresh.initialize();
      if(!mounted || token != generation) {await fresh.dispose();return;}
      await fresh.seekTo(position);
      setState(() => controller = fresh);
      await fresh.play();
    } catch (_) {
      await fresh.dispose();
      if(mounted && token == generation) setState(() => error = 'پخش ویدیو ممکن نشد. اتصال یا منبع را بررسی کنید.');
    }
  }
  @override
  void initState() {super.initState();if(widget.sources.isNotEmpty) load(widget.sources.keys.first);}
  @override
  void dispose() {generation++;controller?.dispose();super.dispose();}
  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(backgroundColor: Colors.black,appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(child: Column(children: [Expanded(child: Center(child:
        widget.sources.isEmpty ? const Text('منبع ویدیویی برای این اثر ثبت نشده است.') :
        error != null ? Text(error!) : c == null ? const CircularProgressIndicator() :
        AspectRatio(aspectRatio: c.value.aspectRatio,child: VideoPlayer(c)))),
        if(c != null) ...[
          VideoProgressIndicator(c,allowScrubbing: true,padding: const EdgeInsets.all(16)),
          Wrap(spacing: 12,alignment: WrapAlignment.center,children: [
            IconButton(tooltip: 'ده ثانیه عقب',onPressed: () => c.seekTo(Duration(milliseconds: (c.value.position.inMilliseconds-10000).clamp(0,c.value.duration.inMilliseconds).toInt())),icon: const Icon(Icons.replay_10)),
            ValueListenableBuilder<VideoPlayerValue>(valueListenable: c,builder: (_,v,__) => IconButton(
              tooltip: v.isPlaying ? 'توقف' : 'پخش',onPressed: () => v.isPlaying ? c.pause() : c.play(),icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow))),
            PopupMenuButton<double>(tooltip: 'سرعت پخش',onSelected: c.setPlaybackSpeed,
              itemBuilder: (_) => [.5,1.0,1.25,1.5,2.0].map((v) => PopupMenuItem(value: v,child: Text('$v ×'))).toList(),child: const Padding(padding: EdgeInsets.all(12),child: Text('سرعت'))),
            PopupMenuButton<String>(tooltip: 'کیفیت',onSelected: load,itemBuilder: (_) => widget.sources.keys.map((k) => PopupMenuItem(value: k,child: Text(k))).toList(),child: const Padding(padding: EdgeInsets.all(12),child: Text('کیفیت'))),
            if(widget.introEnd != null) TextButton(onPressed: () => c.seekTo(widget.introEnd!),child: const Text('رد تیتراژ')),
            if(widget.next != null) TextButton(onPressed: widget.next,child: const Text('قسمت بعدی')),
          ]),
        ],const SizedBox(height: 20),
      ])));
  }
}