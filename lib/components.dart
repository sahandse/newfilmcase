import 'package:flutter/material.dart';
import 'catalog.dart';
import 'theme.dart';
import 'fa.dart';

/// PosterCard - 2:3 aspect ratio card with authentic gradient and glow
class PosterCard extends StatefulWidget {
  final Movie movie;
  final VoidCallback? onTap;
  final VoidCallback? onFocus;
  final double ratio;
  final bool showLabel;
  final bool isTv;

  const PosterCard({
    super.key,
    required this.movie,
    this.onTap,
    this.onFocus,
    this.ratio = 2 / 3,
    this.showLabel = true,
    this.isTv = false,
  });

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (value) {
        setState(() => _focused = value);
        if (value) widget.onFocus?.call();
      },
      child: AnimatedScale(
        scale: _focused ? 1.10 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: AnimatedSlide(
          offset: (_hovered && !widget.isTv) ? const Offset(0, -0.04) : Offset.zero,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: InkWell(
            onHover: (value) => setState(() => _hovered = value),
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AspectRatio(
                  aspectRatio: widget.ratio,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: _focused
                          ? Border.all(color: NarenjTheme.orange, width: 3)
                          : Border.all(color: Colors.transparent, width: 3),
                      boxShadow: _focused
                          ? [
                              const BoxShadow(
                                color: Color(0x66FF6A00),
                                blurRadius: 18,
                                spreadRadius: 4,
                              )
                            ]
                          : [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.35),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ],
                      // Diagonal background gradient: film color to dark
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [widget.movie.color, widget.movie.darkColor],
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Radial light at top-right (circle at 72% 22%)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              gradient: RadialGradient(
                                center: const Alignment(0.44, -0.56),
                                radius: 0.85,
                                colors: [
                                  NarenjTheme.light(widget.movie.color),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.70],
                              ),
                            ),
                          ),
                        ),
                        // Dark shadow gradient from bottom
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(11),
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Colors.black87],
                                stops: [0.35, 1.0],
                              ),
                            ),
                          ),
                        ),
                        // Title inside poster at bottom right
                        Positioned(
                          right: 10,
                          bottom: 10,
                          left: 10,
                          child: Text(
                            widget.movie.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                              color: NarenjTheme.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.showLabel) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${widget.movie.genre} • ★ ${widget.movie.rating}',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: NarenjTheme.muted,
                      fontWeight: FontWeight.w600,
                    ),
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

/// WideCard - 16:9 aspect ratio card with 3px orange progress bar for continue watching
class WideCard extends StatelessWidget {
  final Movie movie;
  final double progress;
  final VoidCallback? onTap;

  const WideCard({
    super.key,
    required this.movie,
    this.progress = 0.40,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PosterCard(
          movie: movie,
          ratio: 16 / 9,
          showLabel: false,
          onTap: onTap,
        ),
        const SizedBox(height: 6),
        // 3px orange progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: progress > 0 ? progress : (movie.continueProgress > 0 ? movie.continueProgress : 0.4),
            minHeight: 3,
            color: NarenjTheme.orange,
            backgroundColor: const Color(0x30FFFFFF),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          movie.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: NarenjTheme.text,
          ),
        ),
      ],
    );
  }
}

/// Top10Card - Identity element with 84px orange outline number behind poster
class Top10Card extends StatelessWidget {
  final Movie movie;
  final int rank;
  final VoidCallback? onTap;
  final double posterWidth;
  final double numberFontSize;

  const Top10Card({
    super.key,
    required this.movie,
    required this.rank,
    this.onTap,
    this.posterWidth = 100,
    this.numberFontSize = 84,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomRight,
      children: [
        // Giant 84px outline number (transparent inside, 2px orange stroke)
        Positioned(
          right: 0,
          bottom: 20,
          child: Text(
            '$rank',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: numberFontSize,
              height: 0.80,
              fontWeight: FontWeight.w900,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2.5
                ..color = NarenjTheme.orange,
            ),
          ),
        ),
        // Poster card offset to the left in RTL so the number peeks from behind
        Padding(
          padding: EdgeInsets.only(right: numberFontSize * 0.35),
          child: SizedBox(
            width: posterWidth,
            child: PosterCard(
              movie: movie,
              ratio: 2 / 3,
              showLabel: false,
              onTap: onTap,
            ),
          ),
        ),
      ],
    );
  }
}

/// HeroBanner - 430px Web / 300px Phone / Dynamic TV Hero Banner
class HeroBanner extends StatelessWidget {
  final Movie movie;
  final double height;
  final VoidCallback onWatch;
  final VoidCallback? onAddList;
  final bool isMobile;

  const HeroBanner({
    super.key,
    required this.movie,
    required this.onWatch,
    this.onAddList,
    this.height = 430,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
      height: height,
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 18 : 36),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isMobile ? 22 : 24),
        gradient: RadialGradient(
          center: const Alignment(-0.5, -0.4),
          radius: 1.35,
          colors: [
            NarenjTheme.light(movie.color),
            movie.darkColor,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      alignment: Alignment.bottomRight,
      child: Stack(
        children: [
          // Background fade gradients matching CSS prototype
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isMobile ? 22 : 24),
                gradient: const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xEE0B0B0D), Colors.transparent],
                  stops: [0.0, 0.75],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isMobile ? 22 : 24),
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.transparent, Color(0xCC0B0B0D)],
                  stops: [0.35, 1.0],
                ),
              ),
            ),
          ),
          // Content block
          Align(
            alignment: Alignment.bottomRight,
            child: SizedBox(
              width: isMobile ? double.infinity : 480,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Genre & Rating chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0x24FFFFFF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${movie.genre} • ★ ${movie.rating}',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: NarenjTheme.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Headline (46px on Web, 26px on Phone)
                  Text(
                    movie.title,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: isMobile ? 26 : 46,
                      fontWeight: FontWeight.w900,
                      color: NarenjTheme.text,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Synopsis
                  Text(
                    movie.synopsis,
                    maxLines: isMobile ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: isMobile ? 12 : 14,
                      color: const Color(0xFFDDDDDD),
                      height: 1.8,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Action buttons: Primary Orange + Secondary Glass
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton(
                        onPressed: onWatch,
                        style: FilledButton.styleFrom(
                          backgroundColor: NarenjTheme.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('▶ ${Fa.watch}'),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: onAddList,
                        style: TextButton.styleFrom(
                          backgroundColor: NarenjTheme.secondary,
                          foregroundColor: NarenjTheme.text,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text(Fa.addToList),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// SectionRow - Section Title + Horizontally scrollable row
class SectionRow extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final double height;
  final double itemWidth;

  const SectionRow({
    super.key,
    required this.title,
    required this.children,
    this.height = 240,
    this.itemWidth = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: NarenjTheme.text,
            ),
          ),
        ),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: children.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, index) => SizedBox(
              width: itemWidth,
              child: children[index],
            ),
          ),
        ),
      ],
    );
  }
}

/// CommunityCards - «جامعه نارنج» 3 community cards (Hot discussion, Top review, Badges)
class CommunityCards extends StatelessWidget {
  final VoidCallback? onDiscussionTap;
  final VoidCallback? onReviewTap;
  final VoidCallback? onBadgesTap;

  const CommunityCards({
    super.key,
    this.onDiscussionTap,
    this.onReviewTap,
    this.onBadgesTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 24, bottom: 10),
          child: Text(
            Fa.communityNarenj,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: NarenjTheme.text,
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 650;
            final cards = [
              _buildCard(
                title: Fa.hotDiscussionTitle,
                body: Fa.hotDiscussionBody,
                onTap: onDiscussionTap,
              ),
              _buildCard(
                title: Fa.topReviewTitle,
                body: Fa.topReviewBody,
                trailing: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: NarenjTheme.gold,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text('★', style: TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w900)),
                ),
                onTap: onReviewTap,
              ),
              _buildCard(
                title: Fa.yourBadgesTitle,
                body: Fa.spectatorBadge,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildBadge('۱', NarenjTheme.bronze),
                    const SizedBox(width: 4),
                    _buildBadge('۲', NarenjTheme.silver),
                    const SizedBox(width: 4),
                    _buildBadge('۳', NarenjTheme.gold),
                  ],
                ),
                onTap: onBadgesTap,
              ),
            ];

            if (isNarrow) {
              return Column(
                children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: c)).toList(),
              );
            }

            return Row(
              children: cards
                  .map((c) => Expanded(
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: c),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCard({
    required String title,
    required String body,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: NarenjTheme.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0x18FFFFFF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      color: NarenjTheme.text,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: NarenjTheme.muted,
                height: 1.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          fontFamily: 'Vazirmatn',
        ),
      ),
    );
  }
}
