import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/ui/app_routes.dart';
import 'features/auth/auth_model.dart';
import 'features/auth/login_screen.dart';
import 'features/books/book_args.dart';
import 'features/books/book_detail_screen.dart';
import 'features/settings/about_screen.dart';
import 'features/settings/settings_model.dart';
import 'features/shelf/entry_form_args.dart';
import 'features/shelf/entry_form_screen.dart';
import 'features/shelf/shelf_stats_screen.dart';
import 'features/shell/home_shell.dart';

class SpineApp extends StatelessWidget {
  const SpineApp({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = context.watch<SettingsModel>().dark;
    final signedIn = context.watch<AuthModel>().signedIn;
    const seed = Color(0xFF3F5D4E);

    return MaterialApp(
      title: 'Spine',
      debugShowCheckedModeBanner: false,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // The auth gate: no token, no app. A 401 signs out and lands here.
      home: signedIn ? const HomeShell() : const LoginScreen(),
      onGenerateRoute: _route,
    );
  }

  Route<dynamic>? _route(RouteSettings settings) {
    final arguments = settings.arguments;
    if (settings.name == Routes.book && arguments is BookArgs) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => BookDetailScreen(book: arguments.book),
      );
    }
    if (settings.name == Routes.entryForm) {
      final args = arguments is EntryFormArgs ? arguments : null;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => EntryFormScreen(entry: args?.entry, book: args?.book),
      );
    }
    if (settings.name == Routes.shelfStats) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ShelfStatsScreen(),
      );
    }
    if (settings.name == Routes.about) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AboutScreen(),
      );
    }
    return null;
  }
}
