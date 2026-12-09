// A deliberate defect for docs/trace.md: the server sends a string where the
// model expects `progress` to be a number. Run it with:
//   dart run tool/planted_crash.dart
//
// The repository catches this TypeError at the edge and rethrows a
// BadResponseException; the raw trace below is what the crash looks like when
// the catch is removed, and it is what the annotation in docs/trace.md reads.
import 'package:spine/features/shelf/reading_entry.dart';

void main() {
  final broken = <String, dynamic>{
    'id': 'fake-9',
    'workKey': 'OL893415W',
    'title': 'Dune',
    'authors': ['Frank Herbert'],
    'status': 'reading',
    'progress': 'a lot', // the defect: a string, not a number
    'rating': 4,
    'addedAt': '2026-01-05T00:00:00.000',
  };
  ReadingEntry.fromJson(broken);
}
