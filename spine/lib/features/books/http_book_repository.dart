import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import 'book.dart';
import 'book_repository.dart';
import 'books_cache.dart';

/// Open Library, `https://openlibrary.org`.
///
/// Two endpoints, both server-side and keyless:
/// * `GET /search.json?q=…&page=…&limit=…` — the catalogue and its paging;
/// * `GET /works/{key}.json` — the description the search document omits.
///
/// The first page of the last successful search is cached; when the network
/// is gone the repository answers from that file and marks the page `stale`.
class HttpBookRepository implements BookRepository {
  HttpBookRepository(this._api, {this.cache});

  final ApiClient _api;
  final BooksCache? cache;

  static const _fields =
      'key,title,author_name,first_publish_year,cover_i,'
      'number_of_pages_median,edition_count,subject';

  @override
  Future<BookPage> search({
    required String query,
    int page = 1,
    int limit = 20,
  }) async {
    final trimmed = _normalise(query);
    try {
      final json = await _api.getJson(_searchUri(trimmed, page, limit));
      if (json is! Map<String, dynamic>) {
        throw const BadResponseException('books: expected a JSON object');
      }
      final docs = json['docs'];
      if (docs is! List) {
        throw const BadResponseException('books: docs is not a list');
      }
      final items = <Book>[];
      try {
        for (final doc in docs) {
          if (doc is! Map<String, dynamic>) continue;
          final book = Book.fromSearchJson(doc);
          if (book.isValid) items.add(book);
        }
      } on TypeError {
        throw const BadResponseException(
          'books: title, author_name, cover_i or pages has the wrong type',
        );
      }
      final total = (json['numFound'] as num?)?.toInt() ?? items.length;
      final store = cache;
      if (page == 1 && store != null) {
        await store.save(query: trimmed, total: total, items: items);
      }
      return (
        items: items,
        total: total,
        page: page,
        limit: limit,
        fromCache: false,
        savedAt: null,
      );
    } on NoConnectionException {
      if (page == 1) {
        final store = cache;
        final cached = store == null ? null : await store.load();
        if (cached != null) {
          return (
            items: cached.items,
            total: cached.total,
            page: 1,
            limit: limit,
            fromCache: true,
            savedAt: cached.savedAt,
          );
        }
      }
      rethrow; // an empty offline catalogue would lie
    }
  }

  @override
  Future<Book> work(String key, {Book? base}) async {
    final clean = key.replaceFirst('/works/', '').trim();
    if (clean.isEmpty) {
      throw const BadResponseException('book: empty work key');
    }
    final json = await _api.getJson(_api.uri('/works/$clean.json'));
    if (json is! Map<String, dynamic>) {
      throw const BadResponseException('book: expected a JSON object');
    }
    try {
      return Book.fromWorkJson(clean, json, base: base);
    } on TypeError {
      throw const BadResponseException(
        'book: description, subjects or covers has the wrong type',
      );
    }
  }

  Uri _searchUri(String query, int page, int limit) => _api.uri(
    '/search.json',
    {'q': query, 'page': '$page', 'limit': '$limit', 'fields': _fields},
  );

  String _normalise(String query) {
    final trimmed = query.trim();
    return trimmed.isEmpty ? BookRepository.defaultQuery : trimmed;
  }
}
