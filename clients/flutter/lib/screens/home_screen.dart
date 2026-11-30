import 'package:flutter/material.dart';
import '../models/title_item.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/hero_carousel.dart';
import '../widgets/movie_card.dart';
import '../widgets/continue_watching_card.dart';
import '../widgets/top10_card.dart';
import '../widgets/section_header.dart';
import 'detail_screen.dart';
import 'player_screen.dart';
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

  Future<void> _loadHomeData() async {
    setState(() => _isLoading = true);
    final data = await _apiService.getHomeFeed();
    if (mounted) {
      setState(() {
        _feed = data;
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

  void _navigateToPlayer(TitleItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(item: item),
      ),
    );
  }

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
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            )
          : RefreshIndicator(
              color: AppTheme.primary,
              backgroundColor: AppTheme.surfaceElevated,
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
                      onBookmarkTap: (item) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '«${item.displayName}» به لیست من اضافه شد.',
                              style: const TextStyle(fontFamily: AppTheme.fontFamily),
                            ),
                            backgroundColor: AppTheme.surfaceElevated,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),

                    // Quick Category Chips
                    _buildCategoryChips(),

                    // Continue Watching Rail
                    if ((_feed['latest'] ?? []).isNotEmpty) ...[
                      const SectionHeader(
                        title: 'ادامه تماشا',
                        subtitle: 'تماشای دوباره',
                      ),
                      _buildHorizontalRail(
                        height: 190,
                        itemCount: (_feed['latest']!.length).clamp(0, 4),
                        itemBuilder: (context, index) {
                          final item = _feed['latest']![index];
                          return ContinueWatchingCard(
                            item: item,
                            onTap: () => _navigateToPlayer(item),
                          );
                        },
                      ),
                    ],

                    // Top 10 Today Rail (Filimo Identifier)
                    if ((_feed['movies'] ?? []).isNotEmpty) ...[
                      const SectionHeader(
                        title: '۱۰ اثر برتر امروز',
                        subtitle: 'پرطرفدارترین‌ها',
                      ),
                      _buildHorizontalRail(
                        height: 250,
                        itemCount: (_feed['movies']!.length).clamp(0, 10),
                        itemBuilder: (context, index) {
                          final item = _feed['movies']![index];
                          return Top10Card(
                            item: item,
                            rank: index + 1,
                            onTap: () => _navigateToDetail(item),
                          );
                        },
                      ),
                    ],

                    // Latest Movies Rail
                    if ((_feed['movies'] ?? []).isNotEmpty) ...[
                      SectionHeader(
                        title: 'تازه‌ترین فیلم‌ها',
                        subtitle: 'سینمای روز',
                        onMoreTap: () {},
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
                        title: 'سریال‌های پرطرفدار',
                        subtitle: 'قسمت‌های جدید',
                        onMoreTap: () {},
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
                        title: 'دوبله اختصاصی فارسی',
                        subtitle: 'با صدای گویندگان برتر',
                        onMoreTap: () {},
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
            onTap: () => setState(() => _selectedCategory = cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: isSelected ? AppTheme.primary : Colors.white.withOpacity(0.08),
                  width: 0.8,
                ),
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: isSelected ? Colors.black : AppTheme.textPrimary,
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
