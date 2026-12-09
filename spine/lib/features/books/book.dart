/// A book from Open Library: a search document or a work document.
///
/// Open Library is generous but inconsistent: `author_name`, `cover_i` and
/// `number_of_pages_median` are often missing, `description` is a string on
/// one work and `{type, value}` on another, and a cover id may be `-1`.
/// Everything nullable is parsed once, here, so no screen calls `tryParse`.
class Book {
  const Book({
    required this.key,
    required this.title,
    this.authors = const [],
    this.firstPublishYear,
    this.coverId,
    this.pages,
    this.editionCount,
    this.subjects = const [],
    this.description = '',
  });

  /// The work key without its `/works/` prefix, e.g. `OL893415W`.
  final String key;
  final String title;
  final List<String> authors;
  final int? firstPublishYear;
  final int? coverId;
  final int? pages;
  final int? editionCount;
  final List<String> subjects;
  final String description;

  factory Book.fromSearchJson(Map<String, dynamic> json) {
    final rawKey = json['key'] as String? ?? '';
    return Book(
      key: rawKey.replaceFirst('/works/', '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      authors: _strings(json['author_name']),
      firstPublishYear: _int(json['first_publish_year']),
      coverId: _coverId(json['cover_i']),
      pages: _int(json['number_of_pages_median']),
      editionCount: _int(json['edition_count']),
      subjects: _strings(json['subject']).take(10).toList(growable: false),
    );
  }

  /// A work document adds a description and a longer subject list; the search
  /// snapshot fills the fields the work endpoint does not repeat.
  factory Book.fromWorkJson(
    String key,
    Map<String, dynamic> json, {
    Book? base,
  }) {
    final title = (json['title'] as String? ?? '').trim();
    final subjects = _strings(json['subjects']);
    final description = _description(json['description']);
    return Book(
      key: key,
      title: title.isEmpty ? (base?.title ?? 'Untitled') : title,
      authors: base?.authors ?? const [],
      firstPublishYear:
          base?.firstPublishYear ?? _year(json['first_publish_date']),
      coverId: base?.coverId ?? _coverId(json['covers']),
      pages: base?.pages,
      editionCount: base?.editionCount,
      subjects: subjects.isEmpty ? (base?.subjects ?? const []) : subjects,
      description: description.isEmpty
          ? (base?.description ?? '')
          : description,
    );
  }

  factory Book.fromJson(Map<String, dynamic> json) => Book(
    key: json['key'] as String? ?? '',
    title: json['title'] as String? ?? '',
    authors: _strings(json['authors']),
    firstPublishYear: _int(json['firstPublishYear']),
    coverId: _int(json['coverId']),
    pages: _int(json['pages']),
    editionCount: _int(json['editionCount']),
    subjects: _strings(json['subjects']),
    description: json['description'] as String? ?? '',
  );

  /// The cache writes this shape back through [Book.fromJson].
  Map<String, dynamic> toJson() => {
    'key': key,
    'title': title,
    'authors': authors,
    'firstPublishYear': firstPublishYear,
    'coverId': coverId,
    'pages': pages,
    'editionCount': editionCount,
    'subjects': subjects,
    'description': description,
  };

  bool get isValid => key.isNotEmpty && title.isNotEmpty;

  String get authorsLabel =>
      authors.isEmpty ? 'Unknown author' : authors.take(3).join(', ');

  String get yearLabel =>
      firstPublishYear == null ? 'Year unknown' : '$firstPublishYear';

  String get pagesLabel => pages == null ? 'Pages unknown' : '$pages pages';

  String get editionsLabel => switch (editionCount) {
    null => 'Editions unknown',
    1 => '1 edition',
    final count => '$count editions',
  };

  String get descriptionText => description.trim().isEmpty
      ? 'Open Library has no description for this work yet.'
      : description.trim();

  /// `null` means "draw the placeholder": covers 404 more often than not.
  String? get coverUrl {
    final id = coverId;
    if (id == null || id <= 0) return null;
    return 'https://covers.openlibrary.org/b/id/$id-M.jpg';
  }

  /// Search results come without a description; the detail screen fetches the
  /// work document and replaces the snapshot with this method's result.
  Book mergeWork(Book work) => Book(
    key: key,
    title: work.title.isEmpty ? title : work.title,
    authors: authors.isEmpty ? work.authors : authors,
    firstPublishYear: firstPublishYear ?? work.firstPublishYear,
    coverId: coverId ?? work.coverId,
    pages: pages ?? work.pages,
    editionCount: editionCount ?? work.editionCount,
    subjects: work.subjects.isEmpty ? subjects : work.subjects,
    description: work.description.isEmpty ? description : work.description,
  );

  static List<String> _strings(dynamic value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }

  static int? _int(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static int? _coverId(dynamic value) {
    final id = _int(value);
    return id == null || id <= 0 ? null : id;
  }

  /// `description` is a String or `{type, value}`; both shapes are real.
  static String _description(dynamic value) {
    if (value is String) return value.trim();
    if (value is Map<String, dynamic>) {
      final text = value['value'];
      if (text is String) return text.trim();
    }
    return '';
  }

  static int? _year(dynamic value) {
    if (value is num) return value.toInt();
    if (value is String) {
      final match = RegExp(r'\d{4}').firstMatch(value);
      return match == null ? null : int.tryParse(match.group(0) ?? '');
    }
    return null;
  }
}
