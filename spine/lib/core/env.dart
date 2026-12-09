/// The only file that knows the compile-time variable names.
///
/// Every host and the environment name enter the app here and nowhere else:
/// `grep -rn fromEnvironment lib/` must print only this file.
abstract final class Env {
  /// Open Library: server-side search and server-side paging, no API key.
  static const booksHost = String.fromEnvironment(
    'BOOKS_HOST',
    defaultValue: 'openlibrary.org',
  );

  /// The hosted CRUD backend for the user's own shelf rows.
  static const shelfHost = String.fromEnvironment(
    'SHELF_HOST',
    defaultValue: 'api.restful-api.dev',
  );

  /// Open Library asks clients to identify themselves; the value is honest.
  static const userAgent = String.fromEnvironment(
    'USER_AGENT',
    defaultValue: 'Spine/1.0 (kz.arnur.spine)',
  );

  static const useFakes = bool.fromEnvironment('USE_FAKES');

  static const name = String.fromEnvironment('ENV', defaultValue: 'local');

  /// The host the About screen shows first: the catalogue is the bigger API.
  static const host = booksHost;
}
