import 'package:flutter/material.dart';
import '../models/title_item.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';

class ContinueWatchingCard extends StatelessWidget {
  final TitleItem item;
  final double progress; // 0.0 to 1.0
  final int remainingMinutes;
  final VoidCallback onTap;

  const ContinueWatchingCard({
    super.key,
    required this.item,
    required this.onTap,
    this.progress = 0.45,
    this.remainingMinutes = 24,
  });

  @override
  Widget build(BuildContext context) {
    const width = 220.0;
    const height = 124.0; // ~ 16:9

    return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: AppTheme.surfaceElevated,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.backdrop != null || item.poster != null)
                      Image.network(
                        item.backdrop ?? item.poster!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: AppTheme.surfaceElevated),
                      ),

                    // Dark overlay
                    Container(
                      color: Colors.black.withValues(alpha: 0.35),
                    ),

                    // Center Play Button
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 26),
                      ),
                    ),

                    // Progress Bar at Bottom
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 3.5,
                        color: Colors.white.withValues(alpha: 0.2),
                        alignment: Alignment.centerRight,
                        child: FractionallySizedBox(
                          widthFactor: progress.clamp(0.05, 1.0),
                          child: Container(
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                fontFamily: AppTheme.fontFamily,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${PersianUtils.toPersianDigits(remainingMinutes)} دقیقه باقیمانده',
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontFamily: AppTheme.fontFamily,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
