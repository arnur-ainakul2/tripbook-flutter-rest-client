import '../books/book.dart';
import 'reading_entry.dart';

/// The shelf row and/or the catalogue book handed to the form.
class EntryFormArgs {
  const EntryFormArgs({this.entry, this.book});

  final ReadingEntry? entry;
  final Book? book;
}
