import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onSearchTap;
  final VoidCallback onProfileTap;

  const CustomAppBar({
    super.key,
    required this.onSearchTap,
    required this.onProfileTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56.0);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.background.withValues(alpha: 0.85),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Brand Logo (Filimo-style sleek minimalist typography)
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text(
                      'F',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'فیلم‌کیس',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                    Text(
                      'FILMCASE',
                      style: TextStyle(
                        color: AppTheme.primary,
                        fontSize: 9,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Actions: Search & Profile
            Row(
              children: [
                IconButton(
                  onPressed: onSearchTap,
                  icon: const Icon(Icons.search_rounded, color: AppTheme.textPrimary, size: 24),
                  tooltip: 'جستجو',
                ),
                IconButton(
                  onPressed: onProfileTap,
                  icon: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.primary.withValues(alpha: 0.5), width: 1.5),
                    ),
                    child: const Icon(Icons.person_rounded, color: AppTheme.textPrimary, size: 18),
                  ),
                  tooltip: 'پروفایل',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
