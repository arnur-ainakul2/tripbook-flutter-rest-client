import '../books/book.dart';
import 'reading_status.dart';

/// The user's own resource: one book on the shelf, saved to the CRUD backend.
///
/// A snapshot of the catalogue fields (`title`, `authors`, `coverId`,
/// `totalPages`) is stored with the row so the shelf can render offline; the
/// fresh catalogue book is joined on top when the network answers.
class ReadingEntry {
  const ReadingEntry({
    required this.id,
    required this.workKey,
    required this.title,
    required this.authors,
    this.coverId,
    this.totalPages,
    required this.status,
    required this.progress,
    this.rating,
    required this.notes,
    this.startedAt,
    this.finishedAt,
    required this.addedAt,
  });

  final String id;
  final String workKey;
  final String title;
  final List<String> authors;
  final int? coverId;
  final int? totalPages;
  final ReadingStatus status;

  /// Pages read, never a percentage: the total may be unknown.
  final int progress;
  final int? rating;
  final String notes;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime addedAt;

  factory ReadingEntry.fromBook(
    Book book, {
    ReadingStatus status = ReadingStatus.want,
  }) => ReadingEntry(
    id: '',
    workKey: book.key,
    title: book.title,
    authors: book.authors,
    coverId: book.coverId,
    totalPages: book.pages,
    status: status,
    progress: 0,
    notes: '',
    addedAt: DateTime.now(),
  );

  factory ReadingEntry.fromJson(Map<String, dynamic> json) => ReadingEntry(
    id: json['id'] as String? ?? '',
    workKey: json['workKey'] as String? ?? '',
    title: json['title'] as String? ?? 'Untitled',
    authors: _strings(json['authors']),
    coverId: (json['coverId'] as num?)?.toInt(),
    totalPages: (json['totalPages'] as num?)?.toInt(),
    status: ReadingStatus.fromJson(json['status'] as String?),
    progress: (json['progress'] as num?)?.toInt() ?? 0,
    rating: (json['rating'] as num?)?.toInt(),
    notes: json['notes'] as String? ?? '',
    startedAt: DateTime.tryParse(json['startedAt'] as String? ?? ''),
    finishedAt: DateTime.tryParse(json['finishedAt'] as String? ?? ''),
    addedAt:
        DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
  );

  /// The `data` object sent to the backend; the server owns `id`.
  Map<String, dynamic> toJson() => {
    'kind': 'reading',
    'workKey': workKey,
    'title': title,
    'authors': authors,
    'coverId': coverId,
    'totalPages': totalPages,
    'status': status.name,
    'progress': progress,
    'rating': rating,
    'notes': notes,
    'startedAt': startedAt?.toIso8601String(),
    'finishedAt': finishedAt?.toIso8601String(),
    'addedAt': addedAt.toIso8601String(),
  };

  bool get isValid => id.isNotEmpty && workKey.isNotEmpty;

  ReadingEntry copyWith({
    String? id,
    String? workKey,
    String? title,
    List<String>? authors,
    int? coverId,
    int? totalPages,
    ReadingStatus? status,
    int? progress,
    int? rating,
    String? notes,
    DateTime? startedAt,
    DateTime? finishedAt,
    DateTime? addedAt,
  }) => ReadingEntry(
    id: id ?? this.id,
    workKey: workKey ?? this.workKey,
    title: title ?? this.title,
    authors: authors ?? this.authors,
    coverId: coverId ?? this.coverId,
    totalPages: totalPages ?? this.totalPages,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    rating: rating ?? this.rating,
    notes: notes ?? this.notes,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt ?? this.finishedAt,
    addedAt: addedAt ?? this.addedAt,
  );

  static List<String> _strings(dynamic value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }
}
