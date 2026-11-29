import 'package:flutter/material.dart';
import 'catalog.dart';
import 'theme.dart';
import 'fa.dart';

class PosterCard extends StatefulWidget {
  final Movie movie;
  final VoidCallback? onTap, onFocus;
  final double ratio;
  const PosterCard({super.key, required this.movie, this.onTap, this.onFocus, this.ratio = 2/3});
  @override
  State<PosterCard> createState() => _PosterCardState();
}
class _PosterCardState extends State<PosterCard> {
  bool focused = false;
  bool hovered = false;
  @override
  Widget build(BuildContext context) => Focus(
    onFocusChange: (value) { setState(() => focused = value); if(value) widget.onFocus?.call(); },
    child: AnimatedScale(scale: focused ? 1.1 : 1, duration: const Duration(milliseconds: 180),
      child: AnimatedSlide(offset: hovered ? const Offset(0,-.025) : Offset.zero,
      duration: const Duration(milliseconds: 200),
      child: InkWell(onHover: (value) => setState(() => hovered = value),onTap: widget.onTap, borderRadius: BorderRadius.circular(14),
        child: AspectRatio(aspectRatio: widget.ratio, child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
            border: focused ? Border.all(color: NarenjTheme.orange,width: 3) : null,
            boxShadow: focused ? [const BoxShadow(color: Color(0x66FF6A00),blurRadius: 16)] : null,
            gradient: LinearGradient(begin: Alignment.topRight,end: Alignment.bottomLeft,
              colors: [widget.movie.color,NarenjTheme.dark(widget.movie.color)])),
          child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
            gradient: RadialGradient(center: const Alignment(.44,-.56),radius: .85,
              colors: [Color.lerp(widget.movie.color,Colors.white,.3)!,Colors.transparent],stops: const [0,.75])),
          child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(begin: Alignment.topCenter,end: Alignment.bottomCenter,
              colors: [Colors.transparent,Colors.black87])),
            alignment: Alignment.bottomRight,padding: const EdgeInsets.all(10),
            child: Text(widget.movie.title,style: const TextStyle(fontSize: 13,height: 1.3,fontWeight: FontWeight.w800)))),
        ))))));
}
class WideCard extends StatelessWidget {
  final Movie movie;
  final double progress;
  final VoidCallback? onTap;
  const WideCard({super.key,required this.movie,this.progress = .4,this.onTap});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min,children: [
    PosterCard(movie: movie,ratio: 16/9,onTap: onTap),const SizedBox(height: 6),
    LinearProgressIndicator(value: progress,minHeight: 3,color: NarenjTheme.orange,backgroundColor: const Color(0x30FFFFFF)),
  ]);
}
class Top10Card extends StatelessWidget {
  final Movie movie;
  final int rank;
  final VoidCallback? onTap;
  const Top10Card({super.key,required this.movie,required this.rank,this.onTap});
  @override
  Widget build(BuildContext context) => Stack(children: [
    Padding(padding: const EdgeInsetsDirectional.only(start: 32),child: PosterCard(movie: movie,onTap: onTap)),
    Positioned.directional(textDirection: TextDirection.rtl,start: 0,bottom: 0,
      child: Text('$rank',style: TextStyle(fontSize: 84,height: 1,fontWeight: FontWeight.w900,
        foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = NarenjTheme.orange))),
  ]);
}
class HeroBanner extends StatelessWidget {
  final Movie movie;
  final double height;
  final VoidCallback onWatch;
  const HeroBanner({super.key,required this.movie,required this.onWatch,this.height = 430});
  @override
  Widget build(BuildContext context) => AnimatedContainer(duration: const Duration(milliseconds: 300),
    height: height,width: double.infinity,padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
      gradient: RadialGradient(center: const Alignment(-.5,-.4),radius: 1.3,
        colors: [Color.lerp(movie.color,Colors.white,.25)!,NarenjTheme.dark(movie.color)])),
    alignment: Alignment.bottomRight,child: SizedBox(width: 460,child: Column(
      mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.start,children: [
      Chip(label: Text('${movie.genre} • ★ ${movie.rating}')),
      Text(movie.title,style: TextStyle(fontSize: height > 350 ? 46 : 26,fontWeight: FontWeight.w900)),
      Text(movie.synopsis),const SizedBox(height: 14),
      FilledButton(onPressed: onWatch,child: const Text('▶ ${Fa.watch}')),
    ])));
}
class SectionRow extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final double height,width;
  const SectionRow({super.key,required this.title,required this.children,this.height = 240,this.width = 150});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    Padding(padding: const EdgeInsets.symmetric(vertical: 14),child: Text(title,style: const TextStyle(fontSize: 18,fontWeight: FontWeight.w900))),
    SizedBox(height: height,child: ListView.separated(scrollDirection: Axis.horizontal,
      itemCount: children.length,padding: const EdgeInsets.all(10),
      separatorBuilder: (_,__) => const SizedBox(width: 12),itemBuilder: (_,i) => SizedBox(width: width,child: children[i]))),
  ]);
}
