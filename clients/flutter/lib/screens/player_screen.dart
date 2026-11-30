import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/title_item.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';

class PlayerScreen extends StatefulWidget {
  final TitleItem item;
  final String? customUrl;
  final String? customTitle;

  const PlayerScreen({
    super.key,
    required this.item,
    this.customUrl,
    this.customTitle,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  bool _isPlaying = true;
  double _currentPositionSec = 120.0;
  final double _totalDurationSec = 6240.0; // ~1h 44m
  bool _showControls = true;
  double _playbackSpeed = 1.0;
  String _selectedQuality = '۱۰۸۰p';

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
  }

  void _seekBy(double delta) {
    setState(() {
      _currentPositionSec = (_currentPositionSec + delta).clamp(0.0, _totalDurationSec);
    });
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.customTitle ?? widget.item.displayName;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video Surface (or Backdrop preview)
            if (widget.item.backdrop != null || widget.item.poster != null)
              Image.network(
                widget.item.backdrop ?? widget.item.poster!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(Icons.movie_rounded, color: Colors.white24, size: 80),
                ),
              ),

            // Shading
            Container(color: Colors.black.withOpacity(0.55)),

            // Sleek Filimo Overlay Controls
            if (_showControls) ...[
              // Top Bar
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                  child: SafeArea(
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            titleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              fontFamily: AppTheme.fontFamily,
                            ),
                          ),
                        ),
                        // Quality Selector Pill
                        GestureDetector(
                          onTap: _showQualityPicker,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  _selectedQuality,
                                  style: const TextStyle(
                                    color: AppTheme.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: AppTheme.fontFamily,
                                  ),
                                ),
                                const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.primary, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Central Controls: Rewind 10s, Play/Pause, Forward 10s
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      iconSize: 44,
                      icon: const Icon(Icons.replay_10_rounded, color: Colors.white),
                      onPressed: () => _seekBy(-10),
                      tooltip: '۱۰ ثانیه قبل',
                    ),
                    const SizedBox(width: 32),
                    GestureDetector(
                      onTap: () => setState(() => _isPlaying = !_isPlaying),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primary.withOpacity(0.4),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          color: Colors.black,
                          size: 38,
                        ),
                      ),
                    ),
                    const SizedBox(width: 32),
                    IconButton(
                      iconSize: 44,
                      icon: const Icon(Icons.forward_10_rounded, color: Colors.white),
                      onPressed: () => _seekBy(10),
                      tooltip: '۱۰ ثانیه بعد',
                    ),
                  ],
                ),
              ),

              // Bottom Progress Bar & Time
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Progress Slider
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3.5,
                            activeTrackColor: AppTheme.primary,
                            inactiveTrackColor: Colors.white24,
                            thumbColor: AppTheme.primary,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                            overlayColor: AppTheme.primary.withOpacity(0.2),
                          ),
                          child: Slider(
                            value: _currentPositionSec,
                            min: 0,
                            max: _totalDurationSec,
                            onChanged: (val) => setState(() => _currentPositionSec = val),
                          ),
                        ),
                        // Time Row
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                PersianUtils.formatDuration(_currentPositionSec.toInt()),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontFamily: AppTheme.fontFamily,
                                ),
                              ),
                              Text(
                                PersianUtils.formatDuration(_totalDurationSec.toInt()),
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                  fontFamily: AppTheme.fontFamily,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showQualityPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final qualities = ['۱۰۸۰p Full HD', '۷۲۰p HD', '۴۸۰p SD'];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'انتخاب کیفیت پخش',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    fontFamily: AppTheme.fontFamily,
                  ),
                ),
              ),
              ...qualities.map((q) {
                final isSelected = _selectedQuality == q.split(' ').first;
                return ListTile(
                  title: Text(
                    q,
                    style: TextStyle(
                      color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),
                  trailing: isSelected ? const Icon(Icons.check_rounded, color: AppTheme.primary) : null,
                  onTap: () {
                    setState(() => _selectedQuality = q.split(' ').first);
                    Navigator.of(context).pop();
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
