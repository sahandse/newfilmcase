import 'package:flutter/material.dart';
import '../widgets/catalog_skeleton.dart';
import '../models/title_item.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/movie_card.dart';
import '../widgets/section_header.dart';
import 'detail_screen.dart';
import 'search_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  bool _failed = false;
  Map<String, List<TitleItem>> _feed = {};
  String _selectedCategory = 'همه';

  final List<String> _categories = [
    'همه',
    'فیلم‌ها',
    'سریال‌ها',
    'دوبله فارسی',
    'انیمیشن',
    'کره‌ای',
  ];

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  @override
  void dispose() {
    _apiService.close();
    super.dispose();
  }

  Future<void> _loadHomeData() async {
    setState(() => _isLoading = true);
    Map<String, List<TitleItem>> data;
    try { data = await _apiService.getHomeFeed(); } catch (_) {
      if (mounted) setState(() { _failed = true; _isLoading = false; });
      return;
    }
    if (mounted) {
      setState(() {
        _feed = data;
        _failed = false;
        _isLoading = false;
      });
    }
  }

  void _navigateToDetail(TitleItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailScreen(titleId: item.id, initialTitle: item),
      ),
    );
  }

  void _navigateToPlayer(TitleItem item) => _navigateToDetail(item);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: CustomAppBar(
        onSearchTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const SearchScreen()),
          );
        },
        onProfileTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          );
        },
      ),
      body: _isLoading
          ? const CatalogSkeleton()
          : _failed ? Center(child: TextButton.icon(onPressed: _loadHomeData, icon: const Icon(Icons.refresh), label: const Text('خطا در اتصال؛ تلاش دوباره'))) : RefreshIndicator(
              color: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              onRefresh: _loadHomeData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Slider (Filimo Style)
                    HeroCarousel(
                      items: _feed['latest'] ?? [],
                      onDetailTap: _navigateToDetail,
                      onWatchTap: _navigateToPlayer,
                      onBookmarkTap: (item) async {
                        final saved = await FavoritesService.toggleBookmark(item.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              saved ? 'به لیست من اضافه شد.' : 'از لیست من حذف شد.',
                              style: const TextStyle(fontFamily: AppTheme.fontFamily),
                            ),
                            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),

                    // Quick Category Chips
                    _buildCategoryChips(),

                    // Latest Movies Rail
                    if ((_feed['movies'] ?? []).isNotEmpty) ...[
                      SectionHeader(
                        title: 'تازه‌ترین فیلم‌ها',
                        subtitle: 'سینمای روز',
                        onMoreTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen(initialKind: 'movie'))),
                      ),
                      _buildHorizontalRail(
                        height: 245,
                        itemCount: _feed['movies']!.length,
                        itemBuilder: (context, index) {
                          final item = _feed['movies']![index];
                          return MovieCard(
                            item: item,
                            onTap: () => _navigateToDetail(item),
                          );
                        },
                      ),
                    ],

                    // Popular Series Rail
                    if ((_feed['series'] ?? []).isNotEmpty) ...[
                      SectionHeader(
                        title: 'تازه‌ترین سریال‌ها',
                        subtitle: 'تازه‌های آرشیو',
                        onMoreTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen(initialKind: 'series'))),
                      ),
                      _buildHorizontalRail(
                        height: 245,
                        itemCount: _feed['series']!.length,
                        itemBuilder: (context, index) {
                          final item = _feed['series']![index];
                          return MovieCard(
                            item: item,
                            onTap: () => _navigateToDetail(item),
                          );
                        },
                      ),
                    ],

                    // Exclusive Persian Dubbed Rail
                    if ((_feed['dubbed'] ?? []).isNotEmpty) ...[
                      SectionHeader(
                        title: 'دوبله فارسی',
                        subtitle: 'نسخه‌های دوبله‌شده',
                        onMoreTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen(initialLanguage: 'dubbed'))),
                      ),
                      _buildHorizontalRail(
                        height: 245,
                        itemCount: _feed['dubbed']!.length,
                        itemBuilder: (context, index) {
                          final item = _feed['dubbed']![index];
                          return MovieCard(
                            item: item,
                            onTap: () => _navigateToDetail(item),
                          );
                        },
                      ),
                    ],

                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCategoryChips() {
    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = cat == _selectedCategory;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedCategory = cat);
              if (cat != 'همه') Navigator.of(context).push(MaterialPageRoute(builder: (_) => SearchScreen(initialKind: cat == 'فیلم‌ها' ? 'movie' : cat == 'سریال‌ها' ? 'series' : '', initialLanguage: cat == 'دوبله فارسی' ? 'dubbed' : '', initialGenre: cat == 'انیمیشن' ? 'Animation' : '', initialCountry: cat == 'کره‌ای' ? 'Korea' : '')));
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: isSelected ? Theme.of(context).colorScheme.primary : Colors.white.withValues(alpha: 0.08),
                  width: 0.8,
                ),
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: isSelected ? Colors.black : Theme.of(context).colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  fontSize: 12,
                  fontFamily: AppTheme.fontFamily,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHorizontalRail({
    required double height,
    required int itemCount,
    required Widget Function(BuildContext, int) itemBuilder,
  }) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: itemBuilder,
      ),
    );
  }
}
