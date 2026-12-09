import 'book.dart';

/// One page of a server-side search. `total` is Open Library's `numFound`.
typedef BookPage = ({
  List<Book> items,
  int total,
  int page,
  int limit,
  bool fromCache,
  DateTime? savedAt,
});

/// The catalogue: a public, read-only, paged API (Open Library).
abstract interface class BookRepository {
  /// Shown on first launch; empty user queries are normalised to this.
  static const defaultQuery = 'subject:fiction';

  Future<BookPage> search({
    required String query,
    int page = 1,
    int limit = 20,
  });

  /// The work document adds the description the search document omits.
  Future<Book> work(String key, {Book? base});
}
