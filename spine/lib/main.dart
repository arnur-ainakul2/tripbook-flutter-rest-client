import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/env.dart';
import 'core/storage/photo_store.dart';
import 'core/storage/secure_store.dart';
import 'features/auth/auth_model.dart';
import 'features/auth/fake_auth_repository.dart';
import 'features/books/book_repository.dart';
import 'features/books/books_cache.dart';
import 'features/books/books_model.dart';
import 'features/books/fake_book_repository.dart';
import 'features/books/http_book_repository.dart';
import 'features/settings/settings_model.dart';
import 'features/shelf/fake_shelf_repository.dart';
import 'features/shelf/http_shelf_repository.dart';
import 'features/shelf/shelf_cache.dart';
import 'features/shelf/shelf_model.dart';
import 'features/shelf/shelf_repository.dart';

/// The composition root: the only place that chooses real or fake and the
/// only place that names an `Http...` class.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = SharedPreferencesAsync();
  final dark = await prefs.getBool('darkMode') ?? false;
  final avatarPath = await prefs.getString('avatarPath');

  final store = SecureStore();
  final token = await store.readToken();
  final auth = AuthModel(
    const FakeAuthRepository(),
    store,
    signedIn: token != null,
  );

  final BookRepository bookRepository;
  final ShelfRepository shelfRepository;

  if (Env.useFakes) {
    bookRepository = FakeBookRepository();
    shelfRepository = FakeShelfRepository();
  } else {
    // Both hosts are public: a private session token never leaves the app.
    bookRepository = HttpBookRepository(
      ApiClient.create(
        host: Env.booksHost,
        userAgent: Env.userAgent,
        sendToken: false,
        onUnauthorized: auth.signOut,
      ),
      cache: BooksCache(),
    );
    shelfRepository = HttpShelfRepository(
      // api.restful-api.dev answers 401 to an Authorization header from a
      // different issuer, and this public host issued no token: send none.
      ApiClient.create(
        host: Env.shelfHost,
        sendToken: false,
        userAgent: Env.userAgent,
        onUnauthorized: auth.signOut,
      ),
      cache: ShelfCache(),
    );
  }

  final settings = SettingsModel(prefs, dark: dark, avatarPath: avatarPath);
  final books = BooksModel(bookRepository);
  final shelf = ShelfModel(shelfRepository, bookRepository);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: books),
        ChangeNotifierProvider.value(value: shelf),
        Provider<BookRepository>.value(value: bookRepository),
        Provider<PhotoStore>.value(value: PhotoStore()),
      ],
      child: const SpineApp(),
    ),
  );
}
