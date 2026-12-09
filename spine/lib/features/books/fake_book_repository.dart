import '../../core/api/api_exception.dart';
import 'book.dart';
import 'book_repository.dart';

/// Deterministic catalogue for `--dart-define=USE_FAKES=true` and tests.
///
/// It behaves like the real endpoint: it filters on the server side and pages
/// the result, so the UI cannot accidentally depend on a whole-list fetch.
class FakeBookRepository implements BookRepository {
  FakeBookRepository({this.failOnDemand = false});

  bool failOnDemand;

  static const List<Book> seed = [
    Book(
      key: 'OL893415W',
      title: 'Dune',
      authors: ['Frank Herbert'],
      firstPublishYear: 1965,
      pages: 412,
      editionCount: 180,
      subjects: ['Fiction', 'Science fiction', 'Desert planets'],
      description:
          'Paul Atreides arrives on Arrakis with his family and is drawn '
          'into a struggle for the spice that powers the known universe.',
    ),
    Book(
      key: 'OL2754163W',
      title: 'The Left Hand of Darkness',
      authors: ['Ursula K. Le Guin'],
      firstPublishYear: 1969,
      pages: 304,
      editionCount: 96,
      subjects: ['Fiction', 'Science fiction', 'Gender'],
      description:
          'An envoy visits Winter, a planet whose people have no fixed sex, '
          'and learns how much of politics is made of expectation.',
    ),
    Book(
      key: 'OL2747463W',
      title: 'A Wizard of Earthsea',
      authors: ['Ursula K. Le Guin'],
      firstPublishYear: 1968,
      pages: 183,
      editionCount: 120,
      subjects: ['Fiction', 'Fantasy', 'Coming of age'],
      description:
          'Ged releases a shadow he cannot name and spends the rest of the '
          'book learning that the only way out is through.',
    ),
    Book(
      key: 'OL27258W',
      title: 'Neuromancer',
      authors: ['William Gibson'],
      firstPublishYear: 1984,
      pages: 271,
      editionCount: 88,
      subjects: ['Fiction', 'Science fiction', 'Cyberpunk'],
      description:
          'A washed-up console cowboy is hired for one last run through the '
          'matrix, and the job is not what his employer says it is.',
    ),
    Book(
      key: 'OL2755025W',
      title: 'The Dispossessed',
      authors: ['Ursula K. Le Guin'],
      firstPublishYear: 1974,
      pages: 341,
      editionCount: 74,
      subjects: ['Fiction', 'Science fiction', 'Politics'],
      description:
          'A physicist from an anarchist moon travels to its capitalist '
          'neighbour and finds both societies measuring the same distances.',
    ),
    Book(
      key: 'OL35610W',
      title: 'Kindred',
      authors: ['Octavia E. Butler'],
      firstPublishYear: 1979,
      pages: 287,
      editionCount: 61,
      subjects: ['Fiction', 'Science fiction', 'History'],
      description:
          'A writer is pulled back to a Maryland plantation and has to keep '
          'her ancestor alive without becoming part of the thing that owns him.',
    ),
    Book(
      key: 'OL16813011W',
      title: 'The Three-Body Problem',
      authors: ['Liu Cixin'],
      firstPublishYear: 2008,
      pages: 400,
      editionCount: 54,
      subjects: ['Fiction', 'Science fiction', 'First contact'],
      description:
          'A secret military project answers a signal from a dying '
          'civilisation, and the answer takes four hundred years to arrive.',
    ),
    Book(
      key: 'OL267569W',
      title: 'Solaris',
      authors: ['Stanisław Lem'],
      firstPublishYear: 1961,
      pages: 204,
      editionCount: 70,
      subjects: ['Fiction', 'Science fiction', 'First contact'],
      description:
          'A station orbits an ocean that may be thinking, and the ocean '
          'sends each scientist a guest from the worst part of their memory.',
    ),
    Book(
      key: 'OL102749W',
      title: 'Fahrenheit 451',
      authors: ['Ray Bradbury'],
      firstPublishYear: 1953,
      pages: 194,
      editionCount: 140,
      subjects: ['Fiction', 'Science fiction', 'Censorship'],
      description:
          'A fireman whose job is burning books begins to read one, and the '
          'system that made him is not patient with the change.',
    ),
    Book(
      key: 'OL27482W',
      title: 'The Hobbit',
      authors: ['J. R. R. Tolkien'],
      firstPublishYear: 1937,
      pages: 310,
      editionCount: 210,
      subjects: ['Fiction', 'Fantasy', 'Adventure'],
      description:
          'A comfortable hobbit is talked into a mountain, a dragon and a '
          'contract that he keeps forgetting to read.',
    ),
    Book(
      key: 'OL66554W',
      title: 'Pride and Prejudice',
      authors: ['Jane Austen'],
      firstPublishYear: 1813,
      pages: 279,
      editionCount: 260,
      subjects: ['Fiction', 'Classics', 'Romance'],
      description:
          'Elizabeth Bennet and Mr Darcy spend the first half being wrong '
          'about each other and the second half doing something about it.',
    ),
    Book(
      key: 'OL1095425W',
      title: 'Jane Eyre',
      authors: ['Charlotte Brontë'],
      firstPublishYear: 1847,
      pages: 507,
      editionCount: 230,
      subjects: ['Fiction', 'Classics', 'Gothic'],
      description:
          'A governess keeps her independence in a house with a locked room '
          'and an employer who is not telling her everything.',
    ),
    Book(
      key: 'OL167972W',
      title: 'Crime and Punishment',
      authors: ['Fyodor Dostoevsky'],
      firstPublishYear: 1866,
      pages: 671,
      editionCount: 200,
      subjects: ['Fiction', 'Classics', 'Philosophy'],
      description:
          'A student convinces himself that a murder is a thought experiment, '
          'then spends five hundred pages discovering that it is not.',
    ),
    Book(
      key: 'OL26783W',
      title: 'Anna Karenina',
      authors: ['Leo Tolstoy'],
      firstPublishYear: 1878,
      pages: 864,
      editionCount: 190,
      subjects: ['Fiction', 'Classics', 'Marriage'],
      description:
          'Two marriages, one affair and a railway, told with the patience '
          'of a writer who has watched all of it happen in real life.',
    ),
    Book(
      key: 'OL28472W',
      title: 'One Hundred Years of Solitude',
      authors: ['Gabriel García Márquez'],
      firstPublishYear: 1967,
      pages: 417,
      editionCount: 150,
      subjects: ['Fiction', 'Magic realism', 'Family'],
      description:
          'Seven generations of the Buendía family in Macondo, where the '
          'extraordinary is reported in the same voice as the weather.',
    ),
    Book(
      key: 'OL20444W',
      title: 'The Master and Margarita',
      authors: ['Mikhail Bulgakov'],
      firstPublishYear: 1967,
      pages: 384,
      editionCount: 110,
      subjects: ['Fiction', 'Classics', 'Satire'],
      description:
          'The devil arrives in Moscow with a talking cat and a theatre '
          'booking, and the city is too busy to notice what it is losing.',
    ),
    Book(
      key: 'OL1168007W',
      title: '1984',
      authors: ['George Orwell'],
      firstPublishYear: 1949,
      pages: 328,
      editionCount: 310,
      subjects: ['Fiction', 'Science fiction', 'Politics'],
      description:
          'Winston Smith edits the past for a living and starts keeping a '
          'diary, which is the first thing the state cannot allow.',
    ),
    Book(
      key: 'OL64468W',
      title: 'Brave New World',
      authors: ['Aldous Huxley'],
      firstPublishYear: 1932,
      pages: 311,
      editionCount: 170,
      subjects: ['Fiction', 'Science fiction', 'Politics'],
      description:
          'A society that has solved dissatisfaction by removing the things '
          'that cause it meets a man who was raised outside the machine.',
    ),
    Book(
      key: 'OL1387988W',
      title: 'The Name of the Wind',
      authors: ['Patrick Rothfuss'],
      firstPublishYear: 2007,
      pages: 662,
      editionCount: 80,
      subjects: ['Fiction', 'Fantasy', 'Music'],
      description:
          'Kvothe tells the story of how he got his name, and the inn he is '
          'telling it in is not the life he planned.',
    ),
    Book(
      key: 'OL1387989W',
      title: 'Mistborn',
      authors: ['Brandon Sanderson'],
      firstPublishYear: 2006,
      pages: 541,
      editionCount: 72,
      subjects: ['Fiction', 'Fantasy', 'Heist'],
      description:
          'A street thief learns that the ash-covered world has a rulebook '
          'made of metal, and that the rulebook can be edited.',
    ),
    Book(
      key: 'OL7309257W',
      title: 'The Lies of Locke Lamora',
      authors: ['Scott Lynch'],
      firstPublishYear: 2006,
      pages: 499,
      editionCount: 58,
      subjects: ['Fiction', 'Fantasy', 'Heist'],
      description:
          'A con artist in a city of canals plans a retirement he cannot '
          'afford and a revenge he cannot survive.',
    ),
    Book(
      key: 'OL17786436W',
      title: 'Piranesi',
      authors: ['Susanna Clarke'],
      firstPublishYear: 2020,
      pages: 245,
      editionCount: 44,
      subjects: ['Fiction', 'Fantasy', 'Mystery'],
      description:
          'A man keeps a careful journal of an endless house, its statues '
          'and its tides, and does not ask who built it.',
    ),
    Book(
      key: 'OL20936314W',
      title: 'Klara and the Sun',
      authors: ['Kazuo Ishiguro'],
      firstPublishYear: 2021,
      pages: 303,
      editionCount: 39,
      subjects: ['Fiction', 'Science fiction', 'Family'],
      description:
          'An Artificial Friend watches a family from a shop window and '
          'learns that being chosen is not the same as being needed.',
    ),
    Book(
      key: 'OL20893754W',
      title: 'The Midnight Library',
      authors: ['Matt Haig'],
      firstPublishYear: 2020,
      pages: 304,
      editionCount: 51,
      subjects: ['Fiction', 'Speculative fiction', 'Choices'],
      description:
          'Between life and death there is a library where every book is a '
          'life that could have been lived instead.',
    ),
  ];

  @override
  Future<BookPage> search({
    required String query,
    int page = 1,
    int limit = 20,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (failOnDemand) throw const NoConnectionException();
    final matches = [
      for (final book in seed)
        if (_matches(book, query)) book,
    ];
    final start = (page - 1) * limit;
    final items = start >= matches.length
        ? const <Book>[]
        : matches.skip(start).take(limit).toList(growable: false);
    return (
      items: items,
      total: matches.length,
      page: page,
      limit: limit,
      fromCache: false,
      savedAt: null,
    );
  }

  @override
  Future<Book> work(String key, {Book? base}) async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    if (failOnDemand) throw const NoConnectionException();
    final clean = key.replaceFirst('/works/', '').trim();
    for (final book in seed) {
      if (book.key == clean) return base?.mergeWork(book) ?? book;
    }
    throw const NotFoundException('book not found');
  }

  bool _matches(Book book, String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    if (needle.startsWith('subject:')) {
      final subject = needle.substring('subject:'.length).trim();
      if (subject.isEmpty || subject == 'fiction') return true;
      return book.subjects.any(
        (value) => value.toLowerCase().contains(subject),
      );
    }
    return book.title.toLowerCase().contains(needle) ||
        book.authors.any((value) => value.toLowerCase().contains(needle)) ||
        book.subjects.any((value) => value.toLowerCase().contains(needle)) ||
        book.description.toLowerCase().contains(needle);
  }
}
