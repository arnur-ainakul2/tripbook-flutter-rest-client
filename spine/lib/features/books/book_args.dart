import 'book.dart';

/// The search snapshot handed to the detail screen; the work document is
/// fetched there and merged into it.
class BookArgs {
  const BookArgs(this.book);

  final Book book;
}
