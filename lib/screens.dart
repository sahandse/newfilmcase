import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'catalog.dart';
import 'components.dart';
import 'theme.dart';
import 'fa.dart';
import 'player.dart';

// ==========================================
// 1. WEB VIEW (1100px Width Standard Layout)
// ==========================================
class NarenjWebView extends StatefulWidget {
  final CatalogRepository repository;
  final Function(Movie) onMovieSelect;

  const NarenjWebView({
    super.key,
    required this.repository,
    required this.onMovieSelect,
  });

  @override
  State<NarenjWebView> createState() => _NarenjWebViewState();
}

class _NarenjWebViewState extends State<NarenjWebView> {
  String _activeNav = Fa.home;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: FutureBuilder<List<Movie>>(
          future: widget.repository.getLatest(),
          builder: (context, snapshot) {
            final allMovies = snapshot.data ?? narenjCatalog;
            final heroMovie = allMovies.first;
            final continueMovies = allMovies.take(4).toList();

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Transparent Top Navigation Bar on Banner
                  Stack(
                    children: [
                      HeroBanner(
                        movie: heroMovie,
                        height: 430,
                        onWatch: () => widget.onMovieSelect(heroMovie),
                        onAddList: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('«${heroMovie.title}» به لیست من اضافه شد.')),
                          );
                        },
                      ),
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xCC000000), Colors.transparent],
                            ),
                          ),
                          child: Row(
                            children: [
                              // Logo: نا in orange, رنج in white
                              RichText(
                                text: const TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'نا',
                                      style: TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        color: NarenjTheme.orange,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'رنج',
                                      style: TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        color: NarenjTheme.text,
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 32),
                              // Nav Links
                              ...[Fa.home, Fa.movies, Fa.series, Fa.animation, Fa.community].map((nav) {
                                final isActive = _activeNav == nav;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: InkWell(
                                    onTap: () => setState(() => _activeNav = nav),
                                    child: Text(
                                      nav,
                                      style: TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 14,
                                        fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                                        color: isActive ? NarenjTheme.orange : const Color(0xFFDDDDDD),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              const Spacer(),
                              // Search Action
                              IconButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => SearchScreen(repository: widget.repository)),
                                ),
                                icon: const Icon(Icons.search, color: NarenjTheme.text),
                                tooltip: Fa.search,
                              ),
                              const SizedBox(width: 8),
                              // Profile Avatar with Orange Gradient
                              InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                                ),
                                borderRadius: BorderRadius.circular(18),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [NarenjTheme.orange, Color(0xFFFFB703)],
                                    ),
                                  ),
                                  child: const Icon(Icons.person, size: 20, color: Colors.black),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Main Content Body
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row 1: Continue Watching (16:9 WideCards with 3px progress bar)
                        SectionRow(
                          title: Fa.continuing,
                          height: 190,
                          itemWidth: 260,
                          children: continueMovies
                              .map((m) => WideCard(
                                    movie: m,
                                    progress: m.continueProgress,
                                    onTap: () => widget.onMovieSelect(m),
                                  ))
                              .toList(),
                        ),

                        // Row 2: Top 10 Today (Signature 84px outline numbers)
                        SectionRow(
                          title: Fa.top10Today,
                          height: 250,
                          itemWidth: 170,
                          children: List.generate(allMovies.length, (index) {
                            final m = allMovies[index];
                            return Top10Card(
                              movie: m,
                              rank: index + 1,
                              posterWidth: 120,
                              numberFontSize: 84,
                              onTap: () => widget.onMovieSelect(m),
                            );
                          }),
                        ),

                        // Row 3: New Releases (2:3 PosterCards with hover elevation)
                        SectionRow(
                          title: Fa.latest,
                          height: 250,
                          itemWidth: 150,
                          children: allMovies
                              .map((m) => PosterCard(
                                    movie: m,
                                    onTap: () => widget.onMovieSelect(m),
                                  ))
                              .toList(),
                        ),

                        const SizedBox(height: 16),

                        // Community Section («جامعه نارنج»)
                        CommunityCards(
                          onDiscussionTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ExtraScreen('گفتگوی داغ: پایان «شب‌های سرد»'),
                              ),
                            );
                          },
                          onReviewTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ExtraScreen('نقد برتر هفته'),
                              ),
                            );
                          },
                          onBadgesTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ProfileScreen(),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 48),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ==========================================
// 2. ANDROID MOBILE VIEW (360px Width Layout)
// ==========================================
class NarenjMobileView extends StatefulWidget {
  final CatalogRepository repository;
  final Function(Movie) onMovieSelect;

  const NarenjMobileView({
    super.key,
    required this.repository,
    required this.onMovieSelect,
  });

  @override
  State<NarenjMobileView> createState() => _NarenjMobileViewState();
}

class _NarenjMobileViewState extends State<NarenjMobileView> {
  int _activeBottomNav = 0;
  String _activeCategory = Fa.all;

  final List<String> _categories = [
    Fa.all,
    Fa.movies,
    Fa.series,
    Fa.animation,
    Fa.kids,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NarenjTheme.background,
      body: Stack(
        children: [
          // Scrollable Screen Content
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 14, right: 14, top: 16, bottom: 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mobile Header: Logo & Search
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: const TextSpan(
                          children: [
                            TextSpan(
                              text: 'نا',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                color: NarenjTheme.orange,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            TextSpan(
                              text: 'رنج',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                color: NarenjTheme.text,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => SearchScreen(repository: widget.repository)),
                        ),
                        icon: const Icon(Icons.search, size: 24, color: NarenjTheme.text),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Category Filter Chips
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, index) {
                        final cat = _categories[index];
                        final isSelected = _activeCategory == cat;
                        return InkWell(
                          onTap: () => setState(() => _activeCategory = cat),
                          borderRadius: BorderRadius.circular(20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: isSelected ? NarenjTheme.orange : const Color(0x18FFFFFF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                color: isSelected ? Colors.white : NarenjTheme.muted,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 300px Rounded Hero Banner (Radius 22)
                  HeroBanner(
                    movie: narenjCatalog[4], // «سیاره تنها»
                    height: 300,
                    isMobile: true,
                    onWatch: () => widget.onMovieSelect(narenjCatalog[4]),
                    onAddList: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('به لیست من اضافه شد.')),
                      );
                    },
                  ),

                  const SizedBox(height: 12),

                  // Row: Continue Watching (190px wide cards)
                  SectionRow(
                    title: Fa.continuing,
                    height: 155,
                    itemWidth: 190,
                    children: narenjCatalog
                        .take(4)
                        .map((m) => WideCard(
                              movie: m,
                              progress: m.continueProgress,
                              onTap: () => widget.onMovieSelect(m),
                            ))
                        .toList(),
                  ),

                  // Row: Top 10 Today (86px poster width, 68px stroke number)
                  SectionRow(
                    title: Fa.top10Today,
                    height: 180,
                    itemWidth: 135,
                    children: List.generate(narenjCatalog.length, (index) {
                      final m = narenjCatalog[index];
                      return Top10Card(
                        movie: m,
                        rank: index + 1,
                        posterWidth: 86,
                        numberFontSize: 68,
                        onTap: () => widget.onMovieSelect(m),
                      );
                    }),
                  ),

                  // Row: Recommended For You (106px poster cards)
                  SectionRow(
                    title: Fa.recommendedForYou,
                    height: 190,
                    itemWidth: 106,
                    children: narenjCatalog
                        .map((m) => PosterCard(
                              movie: m,
                              onTap: () => widget.onMovieSelect(m),
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          ),

          // Blurred Bottom Navigation Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  height: 68,
                  decoration: const BoxDecoration(
                    color: Color(0xEE101014),
                    border: Border(
                      top: BorderSide(color: Color(0x18FFFFFF)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildBottomNavItem(0, Icons.home_outlined, Icons.home, Fa.home),
                      _buildBottomNavItem(1, Icons.grid_view, Icons.grid_view_rounded, Fa.categories),
                      _buildBottomNavItem(2, Icons.search, Icons.search, Fa.search),
                      _buildBottomNavItem(3, Icons.forum_outlined, Icons.forum, Fa.community),
                      _buildBottomNavItem(4, Icons.person_outline, Icons.person, Fa.profile),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavItem(int index, IconData outline, IconData filled, String label) {
    final isSelected = _activeBottomNav == index;
    return InkWell(
      onTap: () {
        setState(() => _activeBottomNav = index);
        if (index == 1) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen()));
        } else if (index == 2) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => SearchScreen(repository: widget.repository)));
        } else if (index == 3) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ExtraScreen('جامعه')));
        } else if (index == 4) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSelected ? filled : outline,
            color: isSelected ? NarenjTheme.orange : NarenjTheme.muted,
            size: 22,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? NarenjTheme.orange : NarenjTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// 3. ANDROID TV VIEW (960×540 Standard TV)
// ==========================================
class NarenjTvView extends StatefulWidget {
  final CatalogRepository repository;
  final Function(Movie) onMovieSelect;

  const NarenjTvView({
    super.key,
    required this.repository,
    required this.onMovieSelect,
  });

  @override
  State<NarenjTvView> createState() => _NarenjTvViewState();
}

class _NarenjTvViewState extends State<NarenjTvView> {
  late Movie _focusedMovie;
  int _activeRow = 0;
  int _activeIndex = 0;

  final FocusNode _tvFocusScope = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusedMovie = narenjCatalog.first;
  }

  @override
  void dispose() {
    _tvFocusScope.dispose();
    super.dispose();
  }

  void _handleDpad(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    setState(() {
      if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _activeIndex = (_activeIndex + 1).clamp(0, narenjCatalog.length - 1);
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _activeIndex = (_activeIndex - 1).clamp(0, narenjCatalog.length - 1);
      } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        _activeRow = 1;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        _activeRow = 0;
      } else if (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter) {
        widget.onMovieSelect(_focusedMovie);
      }
      _focusedMovie = narenjCatalog[_activeIndex];
    });
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _tvFocusScope,
      autofocus: true,
      onKeyEvent: _handleDpad,
      child: Scaffold(
        backgroundColor: NarenjTheme.background,
        body: Stack(
          children: [
            // Fixed Right Sidebar with TV Icons (width 72)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 72,
              child: Container(
                color: const Color(0xFF0E0E12),
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    // TV Logo initial: «ن»
                    const Text(
                      'ن',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: NarenjTheme.orange,
                      ),
                    ),
                    const SizedBox(height: 36),
                    _buildTvNavIcon(Icons.home, true),
                    const SizedBox(height: 24),
                    _buildTvNavIcon(Icons.search, false),
                    const SizedBox(height: 24),
                    _buildTvNavIcon(Icons.grid_view, false),
                    const SizedBox(height: 24),
                    _buildTvNavIcon(Icons.forum_outlined, false),
                    const Spacer(),
                    _buildTvNavIcon(Icons.person_outline, false),
                  ],
                ),
              ),
            ),

            // Top Banner - Creative TV Element: Dynamically updates to focused movie!
            Positioned(
              right: 72,
              left: 0,
              top: 0,
              height: 290,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.only(right: 40, left: 30, top: 30),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.6, -0.4),
                    radius: 1.4,
                    colors: [
                      NarenjTheme.light(_focusedMovie.color),
                      _focusedMovie.darkColor,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    // Fade bottom
                    Positioned.fill(
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [NarenjTheme.background, Colors.transparent],
                            stops: [0.0, 0.85],
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0x28FFFFFF),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_focusedMovie.genre} • ★ ${_focusedMovie.rating}',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: NarenjTheme.text,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _focusedMovie.title,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            color: NarenjTheme.text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          maxWidth: 460,
                          child: Text(
                            _focusedMovie.synopsis,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              color: Color(0xFFDDDDDD),
                              height: 1.7,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () => widget.onMovieSelect(_focusedMovie),
                          child: const Text('▶ تماشا'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Rows - 2 Rows: «تازه‌ها» and «پرطرفدار»
            Positioned(
              right: 72,
              left: 0,
              bottom: 14,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _activeRow == 0 ? Fa.latest : Fa.popular,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: NarenjTheme.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 175,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        itemCount: narenjCatalog.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 14),
                        itemBuilder: (_, index) {
                          final m = narenjCatalog[index];
                          final isSelected = (_activeIndex == index);
                          return SizedBox(
                            width: 128,
                            child: PosterCard(
                              movie: m,
                              isTv: true,
                              ratio: 2 / 3,
                              showLabel: false,
                              onFocus: () => setState(() {
                                _activeIndex = index;
                                _focusedMovie = m;
                              }),
                              onTap: () {
                                setState(() {
                                  _activeIndex = index;
                                  _focusedMovie = m;
                                });
                                widget.onMovieSelect(m);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTvNavIcon(IconData icon, bool active) {
    return Icon(
      icon,
      size: 22,
      color: active ? NarenjTheme.orange : NarenjTheme.muted,
    );
  }
}

// ==========================================
// 4. MOVIE & SERIES DETAIL SCREEN
// ==========================================
class MovieDetailScreen extends StatelessWidget {
  final Movie movie;

  const MovieDetailScreen({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    final episodes = movie.episodes.isNotEmpty
        ? movie.episodes
        : List.generate(
            5,
            (i) => Episode(
              number: i + 1,
              title: 'قسمت ${i + 1}',
              durationMinutes: 44 + i * 2,
              color: narenjCatalog[(i + 2) % narenjCatalog.length].color,
            ),
          );

    return Scaffold(
      backgroundColor: NarenjTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Poster with Back Button
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: [movie.color, movie.darkColor],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        movie.title,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: NarenjTheme.text,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const Text('›', style: TextStyle(fontSize: 22, color: Colors.white)),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Title
              Text(
                movie.title,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: NarenjTheme.text,
                ),
              ),

              const SizedBox(height: 6),

              // Chips
              Wrap(
                spacing: 8,
                children: [
                  Chip(label: Text('${movie.genre} • ★ ${movie.rating}')),
                  if (movie.isSeries)
                    Chip(label: Text('${movie.seasonsCount} فصل • ${episodes.length} قسمت')),
                  Chip(label: Text(movie.year)),
                ],
              ),

              const SizedBox(height: 10),

              // Synopsis
              Text(
                movie.synopsis,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: NarenjTheme.muted,
                  height: 1.8,
                ),
              ),

              const SizedBox(height: 16),

              // Full-width «پخش قسمت ۱»
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PlayerScreen(
                          title: '${movie.title} - قسمت ۱',
                          sources: movie.streamSources.isNotEmpty
                              ? movie.streamSources
                              : {
                                  '1080p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                                  '720p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                                  '480p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                                },
                        ),
                      ),
                    );
                  },
                  child: const Text('▶ ${Fa.playEpisode1}'),
                ),
              ),

              const SizedBox(height: 8),

              // My List + Download Buttons
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('«${movie.title}» در لیست نشان‌ها ذخیره شد.')),
                        );
                      },
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text(Fa.myList),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('دریافت لینک دانلود با بهترین کیفیت…')),
                        );
                      },
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text(Fa.download),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Episode List (16:9 thumbnails and durations)
              const Text(
                Fa.episodes,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: NarenjTheme.text,
                ),
              ),

              const SizedBox(height: 10),

              ...episodes.map(
                (ep) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: NarenjTheme.card,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 96,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: LinearGradient(
                            colors: [ep.color, NarenjTheme.dark(ep.color)],
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.play_circle_fill, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ep.title,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: NarenjTheme.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${ep.durationMinutes} ${Fa.minute}',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                color: NarenjTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PlayerScreen(
                                title: '${movie.title} - ${ep.title}',
                                sources: movie.streamSources.isNotEmpty
                                    ? movie.streamSources
                                    : {
                                        '1080p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                                        '720p': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
                                      },
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded, color: NarenjTheme.orange),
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
}

// ==========================================
// 5. COMPLEMENTARY SCREENS: OTP, Search, Categories, Profile, Subscription
// ==========================================
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _codeSent = false;
  String? _error;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _submitPhone() {
    final phone = _phoneController.text.trim();
    if (!RegExp(r'^09[0-9]{9}$').hasMatch(phone)) {
      setState(() => _error = 'شماره تلفن همراه معتبر وارد کنید (مثال: ۰۹۱۲۳۴۵۶۷۸۹)');
      return;
    }
    setState(() {
      _error = null;
      _codeSent = true;
    });
  }

  void _verifyOtp() {
    final code = _otpController.text.trim();
    if (code.length < 4) {
      setState(() => _error = 'کد تأیید باید حداقل ۴ رقم باشد');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ورود با موفقیت انجام شد. به نارنج خوش آمدید!')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Fa.loginTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  Fa.loginWelcome,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: NarenjTheme.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _codeSent ? Fa.enterOtp : Fa.phonePrompt,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    color: NarenjTheme.muted,
                  ),
                ),
                const SizedBox(height: 24),
                if (!_codeSent) ...[
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: Fa.phoneLabel,
                      errorText: _error,
                      prefixIcon: const Icon(Icons.phone_iphone, color: NarenjTheme.orange),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _submitPhone,
                    child: const Text(Fa.sendOtp),
                  ),
                ] else ...[
                  TextField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: 'کد پیامک‌شده',
                      errorText: _error,
                      prefixIcon: const Icon(Icons.lock_clock_outlined, color: NarenjTheme.orange),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _verifyOtp,
                    child: const Text(Fa.verifyOtp),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => setState(() => _codeSent = false),
                    child: const Text('ویرایش شماره همراه'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  final CatalogRepository repository;

  const SearchScreen({super.key, required this.repository});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = _query.isEmpty
        ? narenjCatalog
        : narenjCatalog.where((m) => m.title.contains(_query) || m.genre.contains(_query)).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: Fa.searchPlaceholder,
            border: InputBorder.none,
            filled: false,
          ),
          onChanged: (val) => setState(() => _query = val.trim()),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                setState(() => _query = '');
              },
            ),
        ],
      ),
      body: results.isEmpty
          ? const Center(
              child: Text('عنوانی پیدا نشد.', style: TextStyle(color: NarenjTheme.muted)),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 180,
                childAspectRatio: 2 / 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: results.length,
              itemBuilder: (_, index) => PosterCard(
                movie: results[index],
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MovieDetailScreen(movie: results[index]),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = [
      {'name': 'فیلم‌های درام', 'color': const Color(0xFFFF6A00)},
      {'name': 'اکشن و هیجان‌انگیز', 'color': const Color(0xFF1E6BFF)},
      {'name': 'عاشقانه و درام', 'color': const Color(0xFFE0457B)},
      {'name': 'کمدی و سرگرمی', 'color': const Color(0xFFFFB703)},
      {'name': 'علمی‌تخیلی و فانتزی', 'color': const Color(0xFF7C3AED)},
      {'name': 'معمایی و پلیسی', 'color': const Color(0xFF10B981)},
      {'name': 'ماجرایی و سفر', 'color': const Color(0xFF06B6D4)},
      {'name': 'انیمیشن و کودک', 'color': const Color(0xFFEF4444)},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text(Fa.categories)),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 16 / 9,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: categories.length,
        itemBuilder: (_, i) {
          final cat = categories[i];
          final color = cat['color'] as Color;
          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [color, NarenjTheme.dark(color)],
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              cat['name'] as String,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          );
        },
      ),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(Fa.profile)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [NarenjTheme.orange, Color(0xFFFFB703)],
                ),
              ),
              child: const Icon(Icons.person, size: 48, color: Colors.black),
            ),
            const SizedBox(height: 12),
            const Text(
              Fa.guestUser,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: NarenjTheme.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'برای همگام‌سازی لیست من و بج‌ها وارد حساب شوید',
              style: TextStyle(color: NarenjTheme.muted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OtpScreen()),
              ),
              child: const Text('ورود با شماره همراه'),
            ),
            const SizedBox(height: 24),
            const CommunityCards(),
            const SizedBox(height: 24),
            ListTile(
              tileColor: NarenjTheme.card,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: const Icon(Icons.workspace_premium, color: NarenjTheme.orange),
              title: const Text(Fa.buyPlan, style: TextStyle(fontWeight: FontWeight.w800)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final plans = [
      {'title': Fa.planMonthly, 'price': '۹۹٬۰۰۰ تومان', 'popular': false},
      {'title': Fa.planQuarterly, 'price': '۲۴۹٬۰۰۰ تومان', 'popular': true},
      {'title': Fa.planYearly, 'price': '۷۹۰٬۰۰۰ تومان', 'popular': false},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text(Fa.subscriptionTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            Fa.subscriptionSubtitle,
            style: TextStyle(color: NarenjTheme.muted, fontSize: 13, height: 1.8),
          ),
          const SizedBox(height: 20),
          ...plans.map((p) {
            final isPopular = p['popular'] as bool;
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: NarenjTheme.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isPopular ? NarenjTheme.orange : const Color(0x18FFFFFF),
                  width: isPopular ? 2 : 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        p['title'] as String,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      if (isPopular)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: NarenjTheme.orange,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'ویژه',
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    p['price'] as String,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: NarenjTheme.orange),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('انتقال به درگاه پرداخت شاپرک…')),
                      );
                    },
                    child: const Text('انتخاب و پرداخت'),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ExtraScreen extends StatelessWidget {
  final String title;

  const ExtraScreen(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          'بخش «$title» به زودی با قابلیت‌های تعاملی بیشتر فعال می‌شود.',
          style: const TextStyle(color: NarenjTheme.muted, fontSize: 14),
        ),
      ),
    );
  }
}
