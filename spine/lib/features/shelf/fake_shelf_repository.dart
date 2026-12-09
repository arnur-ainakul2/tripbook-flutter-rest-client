import '../../core/api/api_exception.dart';
import '../books/fake_book_repository.dart';
import 'reading_entry.dart';
import 'reading_status.dart';
import 'shelf_repository.dart';

/// Deterministic in-memory shelf for tests and `USE_FAKES=true`.
///
/// The seed rows point at keys from [FakeBookRepository.seed], so the fake
/// catalogue and the fake shelf demonstrate the join without a network.
class FakeShelfRepository implements ShelfRepository {
  FakeShelfRepository({List<ReadingEntry>? seed, this.failOnDemand = false})
    : _entries = [...(seed ?? _defaultSeed)];

  bool failOnDemand;

  final List<ReadingEntry> _entries;
  int _nextId = 100;

  static List<ReadingEntry> get _defaultSeed => [
    _entry(0, id: 'fake-1', status: ReadingStatus.reading, progress: 120)
        .copyWith(rating: 4, startedAt: DateTime(2026, 1, 10))
        .copyWith(addedAt: DateTime(2026, 1, 5)),
    _entry(1, id: 'fake-2', status: ReadingStatus.finished, progress: 304)
        .copyWith(
          rating: 5,
          startedAt: DateTime(2025, 12, 1),
          finishedAt: DateTime(2025, 12, 20),
        )
        .copyWith(addedAt: DateTime(2025, 11, 20)),
    _entry(
      2,
      id: 'fake-3',
      status: ReadingStatus.want,
      progress: 0,
    ).copyWith(addedAt: DateTime(2026, 2, 1)),
    _entry(
      21,
      id: 'fake-4',
      status: ReadingStatus.reading,
      progress: 75,
    ).copyWith(addedAt: DateTime(2026, 2, 14)),
  ];

  static ReadingEntry _entry(
    int index, {
    required String id,
    required ReadingStatus status,
    required int progress,
  }) {
    final book = FakeBookRepository.seed[index];
    return ReadingEntry(
      id: id,
      workKey: book.key,
      title: book.title,
      authors: book.authors,
      coverId: book.coverId,
      totalPages: book.pages,
      status: status,
      progress: progress,
      notes: '',
      addedAt: DateTime(2026, 1, 1),
    );
  }

  void _guard() {
    if (failOnDemand) throw const NoConnectionException();
  }

  @override
  Future<ShelfSnapshot> getAll() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    _guard();
    return ShelfSnapshot(
      items: [..._entries]..sort((a, b) => b.addedAt.compareTo(a.addedAt)),
      fromCache: false,
    );
  }

  @override
  Future<ReadingEntry> getById(String id) async {
    _guard();
    return _entries.firstWhere(
      (entry) => entry.id == id,
      orElse: () => throw const NotFoundException('shelf row not found'),
    );
  }

  @override
  Future<ReadingEntry> create(ReadingEntry entry) async {
    _guard();
    final saved = entry.copyWith(id: 'local-${_nextId++}');
    _entries.add(saved);
    return saved;
  }

  @override
  Future<ReadingEntry> update(ReadingEntry entry) async {
    _guard();
    final index = _entries.indexWhere((item) => item.id == entry.id);
    if (index < 0) throw const NotFoundException('shelf row not found');
    _entries[index] = entry;
    return entry;
  }

  @override
  Future<void> delete(String id) async {
    _guard();
    _entries.removeWhere((entry) => entry.id == id);
  }
}
