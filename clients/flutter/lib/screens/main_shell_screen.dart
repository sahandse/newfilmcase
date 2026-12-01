import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';

class MainShellScreen extends StatefulWidget {
  final List<Widget>? screens;
  const MainShellScreen({super.key, this.screens});
  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}
class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;
  static const _labels = ['خانه', 'کاوش', 'کتابخانه', 'پروفایل'];
  static const _icons = [Icons.home_outlined, Icons.explore_outlined,
    Icons.bookmarks_outlined, Icons.person_outline_rounded];
  late final List<Widget> _screens = widget.screens ?? const [
    HomeScreen(), SearchScreen(), LibraryScreen(), ProfileScreen(),
  ];
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, size) {
    final wide = size.maxWidth >= 900;
    final content = IndexedStack(index: _currentIndex, children: _screens);
    return Scaffold(
      body: wide ? Row(children: [
        NavigationRail(
          extended: size.maxWidth >= 1200,
          backgroundColor: AppTheme.surface,
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          leading: const Padding(padding: EdgeInsets.symmetric(vertical: 24),
            child: Tooltip(message: 'Filmcase', child: Icon(Icons.theaters_rounded,
              color: AppTheme.primary, size: 36))),
          destinations: List.generate(_labels.length, (index) =>
            NavigationRailDestination(icon: Icon(_icons[index]), label: Text(_labels[index]))),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: content),
      ]) : content,
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: List.generate(_labels.length, (index) => NavigationDestination(
          icon: Icon(_icons[index]), label: _labels[index])),
      ),
    );
  });
}
