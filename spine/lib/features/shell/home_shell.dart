import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../books/books_screen.dart';
import '../settings/settings_screen.dart';
import '../shelf/shelf_model.dart';
import '../shelf/shelf_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    // select: only the badge depends on the count, so a page edit does not
    // rebuild the whole navigation bar.
    final reading = context.select<ShelfModel, int>(
      (model) => model.readingCount,
    );

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const BooksScreen(),
          ShelfScreen(onExplore: () => _select(0)),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.manage_search),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: reading > 0,
              label: Text('$reading'),
              child: const Icon(Icons.collections_bookmark_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: reading > 0,
              label: Text('$reading'),
              child: const Icon(Icons.collections_bookmark),
            ),
            label: 'Shelf',
          ),
          const NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
