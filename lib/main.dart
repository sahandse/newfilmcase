import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme.dart';
import 'catalog.dart';
import 'fa.dart';
import 'screens.dart';

void main() {
  runApp(const NarenjApp());
}

class NarenjApp extends StatelessWidget {
  const NarenjApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: Fa.appName,
      theme: NarenjTheme.data,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const NarenjMasterStage(),
    );
  }
}

/// Master Multi-Platform Shell
/// Seamlessly provides Web (1100px), Mobile (360px), and Android TV (960x540) view modes
class NarenjMasterStage extends StatefulWidget {
  const NarenjMasterStage({super.key});

  @override
  State<NarenjMasterStage> createState() => _NarenjMasterStageState();
}

class _NarenjMasterStageState extends State<NarenjMasterStage> {
  final CatalogRepository _repository = MockCatalogRepository();

  // Mode: 'web', 'mobile', 'tv'
  late String _currentMode;

  @override
  void initState() {
    super.initState();
    const isTvEnv = bool.fromEnvironment('TV');
    _currentMode = isTvEnv ? 'tv' : 'web';
  }

  void _openDetail(Movie movie) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MovieDetailScreen(movie: movie),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const isTvEnv = bool.fromEnvironment('TV');

    // If compiled with -DTV=true, directly run TV interface
    if (isTvEnv) {
      return NarenjTvView(
        repository: _repository,
        onMovieSelect: _openDetail,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF070709),
      // Top platform switcher bar (matching reference film-app-ui.html header)
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          color: const Color(0xFF141418),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                RichText(
                  text: const TextSpan(
                    children: [
                      TextSpan(
                        text: 'نارنج — ',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          color: NarenjTheme.orange,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      TextSpan(
                        text: 'پروتوتایپ چندپلتفرمه',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          color: NarenjTheme.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Platform Switcher Tabs: Web, Mobile, TV
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F1F26),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x22FFFFFF)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildPlatformTab('web', 'وب (۱۱۰۰)'),
                      _buildPlatformTab('mobile', 'اندروید (۳۶۰)'),
                      _buildPlatformTab('tv', 'اندروید تی‌وی (۵۴۰×۹۶۰)'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _buildCurrentStage(),
        ),
      ),
    );
  }

  Widget _buildPlatformTab(String modeKey, String label) {
    final isSelected = _currentMode == modeKey;
    return InkWell(
      onTap: () => setState(() => _currentMode = modeKey),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? NarenjTheme.orange : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : NarenjTheme.muted,
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStage() {
    switch (_currentMode) {
      case 'mobile':
        // 360px Phone Frame with rounded bezel
        return Container(
          key: const ValueKey('mobile_stage'),
          width: 360,
          height: 740,
          margin: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: NarenjTheme.background,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: const Color(0xFF26262C), width: 8),
            boxShadow: const [
              BoxShadow(color: Colors.black87, blurRadius: 28, spreadRadius: 4),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: NarenjMobileView(
              repository: _repository,
              onMovieSelect: _openDetail,
            ),
          ),
        );

      case 'tv':
        // 960x540 Android TV Frame with D-pad Hint
        return Column(
          key: const ValueKey('tv_stage'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 960,
              height: 540,
              decoration: BoxDecoration(
                color: NarenjTheme.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF26262C), width: 4),
                boxShadow: const [
                  BoxShadow(color: Colors.black87, blurRadius: 36, spreadRadius: 6),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: NarenjTvView(
                  repository: _repository,
                  onMovieSelect: _openDetail,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              Fa.tvHint,
              style: TextStyle(color: NarenjTheme.muted, fontSize: 13, fontFamily: 'Vazirmatn'),
            ),
          ],
        );

      case 'web':
      default:
        // Full Web Layout (1100px constrained)
        return SizedBox(
          key: const ValueKey('web_stage'),
          width: double.infinity,
          height: double.infinity,
          child: NarenjWebView(
            repository: _repository,
            onMovieSelect: _openDetail,
          ),
        );
    }
  }
}
