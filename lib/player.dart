import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'theme.dart';
import 'fa.dart';

/// Full-featured Video Player Screen
/// Supports Quality Selection, Subtitles, Playback Speed, Skip Intro, and Next Episode
class PlayerScreen extends StatefulWidget {
  final String title;
  final Map<String, String> sources;
  final VoidCallback? onNextEpisode;
  final Duration? introDuration;

  const PlayerScreen({
    super.key,
    required this.title,
    required this.sources,
    this.onNextEpisode,
    this.introDuration = const Duration(seconds: 85),
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _controller;
  String? _selectedQuality;
  String _selectedSubtitle = Fa.subtitlePersian;
  double _playbackSpeed = 1.0;
  String? _error;
  bool _controlsVisible = true;
  int _initToken = 0;

  @override
  void initState() {
    super.initState();
    if (widget.sources.isNotEmpty) {
      _selectedQuality = widget.sources.keys.first;
      _initializeQuality(_selectedQuality!);
    }
  }

  Future<void> _initializeQuality(String qualityKey) async {
    final token = ++_initToken;
    final previousPosition = _controller?.value.position ?? Duration.zero;
    final oldController = _controller;

    setState(() {
      _controller = null;
      _selectedQuality = qualityKey;
      _error = null;
    });

    await oldController?.dispose();

    final rawUrl = widget.sources[qualityKey];
    if (rawUrl == null || rawUrl.isEmpty) {
      if (mounted && token == _initToken) {
        setState(() => _error = 'منبع ویدیویی برای کیفیت $qualityKey موجود نیست.');
      }
      return;
    }

    final freshController = VideoPlayerController.networkUrl(Uri.parse(rawUrl));
    try {
      await freshController.initialize();
      if (!mounted || token != _initToken) {
        await freshController.dispose();
        return;
      }
      if (previousPosition > Duration.zero) {
        await freshController.seekTo(previousPosition);
      }
      freshController.setPlaybackSpeed(_playbackSpeed);
      setState(() => _controller = freshController);
      await freshController.play();
    } catch (e) {
      await freshController.dispose();
      if (mounted && token == _initToken) {
        setState(() => _error = 'خطا در بارگذاری ویدیو. لطفاً اتصال اینترنت خود را بررسی کنید.');
      }
    }
  }

  @override
  void dispose() {
    _initToken++;
    _controller?.dispose();
    super.dispose();
  }

  void _seekRelative(int seconds) {
    final c = _controller;
    if (c == null) return;
    final current = c.value.position.inSeconds;
    final total = c.value.duration.inSeconds;
    final target = (current + seconds).clamp(0, total);
    c.seekTo(Duration(seconds: target));
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withOpacity(0.6),
        title: Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        leading: BackButton(onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: GestureDetector(
          onTap: () => setState(() => _controlsVisible = !_controlsVisible),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Video Player Layer
              Center(
                child: widget.sources.isEmpty
                    ? const Text('منبع ویدیویی یافت نشد.', style: TextStyle(color: NarenjTheme.muted))
                    : _error != null
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(_error!, style: const TextStyle(color: Colors.redAccent), textAlign: TextAlign.center),
                          )
                        : c == null || !c.value.isInitialized
                            ? const CircularProgressIndicator(color: NarenjTheme.orange)
                            : AspectRatio(
                                aspectRatio: c.value.aspectRatio,
                                child: VideoPlayer(c),
                              ),
              ),

              // Subtitles Simulation Layer
              if (_selectedSubtitle != Fa.subtitleOff && c != null && c.value.isPlaying)
                Positioned(
                  bottom: 80,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _selectedSubtitle == Fa.subtitlePersian ? 'زیرنویس هماهنگ فارسی نارنج' : 'English subtitles active',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

              // Controls Overlay Layer
              if (_controlsVisible && c != null && c.value.isInitialized)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withOpacity(0.45),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top bar actions: Skip Intro
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (widget.introDuration != null && c.value.position < widget.introDuration!)
                                FilledButton.icon(
                                  onPressed: () => c.seekTo(widget.introDuration!),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: NarenjTheme.orange,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  ),
                                  icon: const Icon(Icons.fast_forward_rounded, size: 16),
                                  label: const Text(Fa.skipIntro, style: TextStyle(fontSize: 12)),
                                ),
                            ],
                          ),
                        ),

                        // Center Controls: Rewind 10s, Play/Pause, Forward 10s
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              iconSize: 42,
                              color: Colors.white,
                              tooltip: Fa.replay10,
                              onPressed: () => _seekRelative(-10),
                              icon: const Icon(Icons.replay_10_rounded),
                            ),
                            const SizedBox(width: 24),
                            ValueListenableBuilder<VideoPlayerValue>(
                              valueListenable: c,
                              builder: (_, val, __) => IconButton(
                                iconSize: 58,
                                color: NarenjTheme.orange,
                                onPressed: () => val.isPlaying ? c.pause() : c.play(),
                                icon: Icon(val.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill),
                              ),
                            ),
                            const SizedBox(width: 24),
                            IconButton(
                              iconSize: 42,
                              color: Colors.white,
                              tooltip: Fa.forward10,
                              onPressed: () => _seekRelative(10),
                              icon: const Icon(Icons.forward_10_rounded),
                            ),
                          ],
                        ),

                        // Bottom Controls Bar
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [Colors.black87, Colors.transparent],
                            ),
                          ),
                          child: Column(
                            children: [
                              // Progress Scrubbing Bar
                              VideoProgressIndicator(
                                c,
                                allowScrubbing: true,
                                colors: const VideoProgressColors(
                                  playedColor: NarenjTheme.orange,
                                  bufferedColor: Color(0x55FFFFFF),
                                  backgroundColor: Color(0x33FFFFFF),
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Time & Control Actions
                              Row(
                                children: [
                                  // Time Label
                                  ValueListenableBuilder<VideoPlayerValue>(
                                    valueListenable: c,
                                    builder: (_, val, __) => Text(
                                      '${_formatDuration(val.position)} / ${_formatDuration(val.duration)}',
                                      style: const TextStyle(fontSize: 12, color: Colors.white70),
                                      textDirection: TextDirection.ltr,
                                    ),
                                  ),
                                  const Spacer(),

                                  // Quality Menu Button
                                  PopupMenuButton<String>(
                                    tooltip: Fa.quality,
                                    initialValue: _selectedQuality,
                                    onSelected: (q) => _initializeQuality(q),
                                    itemBuilder: (_) => widget.sources.keys
                                        .map((k) => PopupMenuItem(
                                              value: k,
                                              child: Text('کیفیت $k', style: TextStyle(
                                                color: k == _selectedQuality ? NarenjTheme.orange : Colors.white,
                                                fontWeight: k == _selectedQuality ? FontWeight.bold : FontWeight.normal,
                                              )),
                                            ))
                                        .toList(),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0x22FFFFFF),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        _selectedQuality ?? Fa.quality,
                                        style: const TextStyle(fontSize: 12, color: Colors.white),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 8),

                                  // Subtitle Menu Button
                                  PopupMenuButton<String>(
                                    tooltip: Fa.subtitle,
                                    initialValue: _selectedSubtitle,
                                    onSelected: (sub) => setState(() => _selectedSubtitle = sub),
                                    itemBuilder: (_) => [
                                      Fa.subtitlePersian,
                                      Fa.subtitleEnglish,
                                      Fa.subtitleOff,
                                    ].map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0x22FFFFFF),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        _selectedSubtitle,
                                        style: const TextStyle(fontSize: 12, color: Colors.white),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(width: 8),

                                  // Playback Speed Button
                                  PopupMenuButton<double>(
                                    tooltip: Fa.speed,
                                    initialValue: _playbackSpeed,
                                    onSelected: (sp) {
                                      setState(() => _playbackSpeed = sp);
                                      c.setPlaybackSpeed(sp);
                                    },
                                    itemBuilder: (_) => [0.75, 1.0, 1.25, 1.5, 2.0]
                                        .map((sp) => PopupMenuItem(value: sp, child: Text('$sp ×')))
                                        .toList(),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0x22FFFFFF),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '$_playbackSpeed ×',
                                        style: const TextStyle(fontSize: 12, color: Colors.white),
                                      ),
                                    ),
                                  ),

                                  // Next Episode Button
                                  if (widget.onNextEpisode != null) ...[
                                    const SizedBox(width: 8),
                                    IconButton(
                                      tooltip: Fa.nextEpisode,
                                      color: NarenjTheme.orange,
                                      onPressed: widget.onNextEpisode,
                                      icon: const Icon(Icons.skip_next_rounded),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}
