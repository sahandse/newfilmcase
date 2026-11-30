import 'package:flutter/material.dart';
import 'catalog.dart';
import 'theme.dart';
import 'fa.dart';

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => const Text.rich(TextSpan(children: [
    TextSpan(text: 'فیلم ',style: TextStyle(color: FilmcaseTheme.text)),TextSpan(text: 'کیس',style: TextStyle(color: FilmcaseTheme.orange)),
  ]),style: TextStyle(fontSize: 22,fontWeight: FontWeight.w900));
}
class FocusCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap, onFocus;
  final bool autofocus, tv;
  const FocusCard({super.key,required this.child,this.onTap,this.onFocus,this.autofocus = false,this.tv = false});
  @override
  State<FocusCard> createState() => _FocusCardState();
}
class _FocusCardState extends State<FocusCard> {
  bool focused = false, hovered = false;
  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(scale: focused && widget.tv ? 1.1 : 1,
      duration: Duration(milliseconds: reduce ? 0 : 180),
      child: Transform.translate(offset: Offset(0,hovered && !widget.tv ? -6 : 0),
        child: Semantics(button: true,child: InkWell(
          autofocus: widget.autofocus,onTap: widget.onTap,
          onFocusChange: (value) {
            setState(() => focused = value);
            if(value) {
              widget.onFocus?.call();
              Scrollable.ensureVisible(context,alignment: .5,duration: Duration(milliseconds: reduce ? 0 : 180));
            }
          },
          onHover: (value) => setState(() => hovered = value),
          borderRadius: BorderRadius.circular(FilmcaseTheme.posterRadius),
          child: AnimatedContainer(duration: Duration(milliseconds: reduce ? 0 : 180),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(FilmcaseTheme.posterRadius),
              border: Border.all(color: focused ? FilmcaseTheme.orange : Colors.transparent,width: 3),
              boxShadow: focused ? [const BoxShadow(color: Color(0x66FF6A00),blurRadius: 16,spreadRadius: 2)] : null),
            child: ClipRRect(borderRadius: BorderRadius.circular(11),child: widget.child))))));
  }
}
class PosterArt extends StatelessWidget {
  final Movie movie;
  final double ratio;
  final bool showTitle;
  final bool compact;
  const PosterArt({super.key,required this.movie,this.ratio = 2/3,this.showTitle = true,this.compact = false});
  @override
  Widget build(BuildContext context) => AspectRatio(aspectRatio: ratio,child: DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(FilmcaseTheme.posterRadius),
      gradient: LinearGradient(begin: Alignment.topRight,end: Alignment.bottomLeft,colors: [movie.color,FilmcaseTheme.dark(movie.color)])),
    child: DecoratedBox(decoration: BoxDecoration(
      image: movie.posterUrl.startsWith('https://') ? DecorationImage(image: NetworkImage(movie.posterUrl),fit: BoxFit.cover,onError: (_,__) {}) : null,
      borderRadius: BorderRadius.circular(FilmcaseTheme.posterRadius),
      gradient: RadialGradient(center: const Alignment(.44,-.56),radius: .85,
        colors: [Color.lerp(movie.color,Colors.white,.3)!,Colors.transparent],stops: const [0,.75])),
      child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(FilmcaseTheme.posterRadius),
        gradient: const LinearGradient(begin: Alignment.topCenter,end: Alignment.bottomCenter,
          colors: [Colors.transparent,Color(0xB8000000)],stops: [.45,1])),
        child: Align(alignment: Alignment.bottomRight,child: Padding(padding: EdgeInsets.all(compact ? 6 : 10),
          child: showTitle ? Text(movie.title,maxLines: 2,overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: compact ? 10 : 13,height: 1.3,fontWeight: FontWeight.w800)) : const SizedBox()))))));
}
class PosterCard extends StatelessWidget {
  final Movie movie;
  final VoidCallback? onTap, onFocus;
  final double ratio;
  final bool tv, autofocus;
  const PosterCard({super.key,required this.movie,this.onTap,this.onFocus,this.ratio = 2/3,this.tv = false,this.autofocus = false});
  @override
  Widget build(BuildContext context) => AspectRatio(aspectRatio: ratio,child: FocusCard(onTap: onTap,onFocus: onFocus,tv: tv,autofocus: autofocus,
    child: PosterArt(movie: movie,ratio: ratio,compact: tv)));
}
class WideCard extends StatelessWidget {
  final Movie movie;
  final double progress;
  final VoidCallback? onTap;
  const WideCard({super.key,required this.movie,this.progress = .4,this.onTap});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.start,children: [
    PosterCard(movie: movie,ratio: 16/9,onTap: onTap),const SizedBox(height: 6),
    LinearProgressIndicator(value: progress.clamp(0,1),minHeight: 3,color: FilmcaseTheme.orange,backgroundColor: const Color(0x30FFFFFF)),
    const SizedBox(height: 6),Text(movie.title,style: const TextStyle(fontSize: 11,color: FilmcaseTheme.muted)),
  ]);
}
class Top10Card extends StatelessWidget {
  final Movie movie;
  final int rank;
  final VoidCallback? onTap;
  final bool compact;
  const Top10Card({super.key,required this.movie,required this.rank,this.onTap,this.compact = false});
  @override
  Widget build(BuildContext context) => Semantics(label: 'رتبه ${Fa.number(rank)}، ${movie.title}',child: Stack(children: [
    Padding(padding: EdgeInsetsDirectional.only(start: rank == 10 ? 58 : 32),child: PosterCard(movie: movie,onTap: onTap)),
    Positioned.directional(textDirection: TextDirection.rtl,start: 0,bottom: 4,
      child: IgnorePointer(child: Text('$rank',style: TextStyle(fontSize: compact ? 68 : 84,height: .8,fontWeight: FontWeight.w900,
        foreground: Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = FilmcaseTheme.orange)))),
  ]));
}
class HeroBanner extends StatelessWidget {
  final Movie movie;
  final double height;
  final VoidCallback onWatch;
  final VoidCallback? onSave;
  final bool saved, mobile, tv;
  const HeroBanner({super.key,required this.movie,required this.onWatch,this.onSave,this.saved = false,
    this.height = 430,this.mobile = false,this.tv = false});
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(mobile ? 22 : 0),
    child: AnimatedContainer(duration: Duration(milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 300),
      height: height,width: double.infinity,
      decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(-.5,-.4),radius: 1.3,
        colors: [Color.lerp(movie.color,Colors.white,.25)!,FilmcaseTheme.dark(movie.color)])),
      child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topRight,end: Alignment.bottomLeft,
        colors: [Color(0xD90B0B0D),Colors.transparent])),
        child: DecoratedBox(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter,end: Alignment.topCenter,
          colors: [FilmcaseTheme.background,Colors.transparent],stops: [0,.7])),
          child: Padding(padding: EdgeInsets.all(mobile ? 16 : tv ? 12 : 36),
            child: Align(alignment: tv ? Alignment.centerRight : Alignment.bottomRight,
              child: SizedBox(width: tv ? 460 : 480,child: Column(mainAxisSize: MainAxisSize.min,crossAxisAlignment: CrossAxisAlignment.start,children: [
                Chip(materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,label: Text('${movie.genre} • ★ ${Fa.number(movie.rating)}')),
                Text(movie.title,maxLines: 2,style: TextStyle(fontSize: mobile ? 26 : tv ? 40 : 46,fontWeight: FontWeight.w900,height: 1.15)),
                const SizedBox(height: 8),Text(movie.synopsis,maxLines: mobile ? 3 : tv ? 1 : 2,overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: mobile ? 12 : tv ? 15 : 14,height: 1.8,color: const Color(0xFFDDDDDD))),
                const SizedBox(height: 14),Wrap(spacing: 8,runSpacing: 8,children: [
                  FilledButton.icon(onPressed: onWatch,icon: const Icon(Icons.play_arrow,size: 18),label: const Text(Fa.watch)),
                  if(onSave != null) TextButton.icon(onPressed: onSave,icon: Icon(saved ? Icons.check : Icons.add,size: 18),label: const Text(Fa.myList)),
                ]),
              ]))))))));
}
class SectionRow extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final double height,width;
  final bool tv;
  const SectionRow({super.key,required this.title,required this.children,this.height = 240,this.width = 150,this.tv = false});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    Padding(padding: EdgeInsets.only(top: tv ? 4 : 18,bottom: 8),child: Text(title,
      style: TextStyle(fontSize: tv ? 18 : 16,fontWeight: FontWeight.w900))),
    SizedBox(height: height,child: ListView.separated(scrollDirection: Axis.horizontal,clipBehavior: Clip.none,
      itemCount: children.length,padding: const EdgeInsets.symmetric(horizontal: 6,vertical: 10),
      separatorBuilder: (_,index) => const SizedBox(width: 12),itemBuilder: (_,i) => Align(alignment: Alignment.topCenter,
        child: SizedBox(width: width,child: children[i])))),
  ]);
}
