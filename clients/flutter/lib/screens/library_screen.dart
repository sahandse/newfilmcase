import 'package:flutter/material.dart';
import '../models/title_item.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../theme/app_theme.dart';
import '../widgets/movie_card.dart';
import 'detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();
  List<TitleItem> _bookmarkedTitles = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadBookmarks();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBookmarks() async {
    setState(() => _isLoading = true);
    final ids = await FavoritesService.getBookmarkedIds();
    final List<TitleItem> loaded = [];
    for (final id in ids) {
      final t = await _apiService.getTitleDetail(id);
      if (t != null) loaded.add(t);
    }
    if (mounted) {
      setState(() {
        _bookmarkedTitles = loaded;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('کتابخانه من'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primary,
          indicatorWeight: 3,
          labelColor: AppTheme.primary,
          unselectedLabelColor: AppTheme.textMuted,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            fontFamily: AppTheme.fontFamily,
          ),
          tabs: const [
            Tab(text: 'نشان‌شده‌ها'),
            Tab(text: 'تاریخچه تماشا'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Bookmarks
          _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
              : _bookmarkedTitles.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bookmark_outline_rounded, size: 54, color: AppTheme.textMuted.withValues(alpha: 0.4)),
                          const SizedBox(height: 12),
                          const Text(
                            'هنوز اثری را به لیست خود اضافه نکرده‌اید.',
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 14,
                              fontFamily: AppTheme.fontFamily,
                            ),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 0.52,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: _bookmarkedTitles.length,
                      itemBuilder: (context, index) {
                        final item = _bookmarkedTitles[index];
                        return MovieCard(
                          item: item,
                          width: double.infinity,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DetailScreen(titleId: item.id, initialTitle: item),
                              ),
                            );
                          },
                        );
                      },
                    ),

          // Tab 2: History
          const Center(
            child: Text(
              'تاریخچه تماشا ذخیره شده است.',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                fontFamily: AppTheme.fontFamily,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
