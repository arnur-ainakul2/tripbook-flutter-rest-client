import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:spine/app.dart';
import 'package:spine/core/storage/photo_store.dart';
import 'package:spine/features/auth/auth_model.dart';
import 'package:spine/features/books/book_repository.dart';
import 'package:spine/features/books/books_model.dart';
import 'package:spine/features/settings/settings_model.dart';
import 'package:spine/features/shelf/shelf_model.dart';

/// `flutter test` has no Android/iOS channel, so preferences need the
/// in-memory platform. Each call starts empty, which keeps tests independent.
void installTestPreferences() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// The whole app with its providers, for the auth-gate widget test.
Widget testApp({
  required AuthModel auth,
  required BooksModel books,
  required ShelfModel shelf,
  required BookRepository repository,
}) {
  installTestPreferences();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(
        value: SettingsModel(SharedPreferencesAsync()),
      ),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: books),
      ChangeNotifierProvider.value(value: shelf),
      Provider<BookRepository>.value(value: repository),
      Provider<PhotoStore>.value(value: PhotoStore()),
    ],
    child: const SpineApp(),
  );
}
