import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:spine/core/api/api_exception.dart';
import 'package:spine/features/books/book.dart';
import 'package:spine/features/books/book_repository.dart';
import 'package:spine/features/books/books_model.dart';
import 'package:spine/features/books/books_screen.dart';
import 'package:spine/features/books/fake_book_repository.dart';

class _FlakyRepo implements BookRepository {
  bool failing = true;
  final _real = FakeBookRepository();

  @override
  Future<BookPage> search({
    required String query,
    int page = 1,
    int limit = 20,
  }) async {
    if (failing) throw const ServerException(503);
    return _real.search(query: query, page: page, limit: limit);
  }

  @override
  Future<Book> work(String key, {Book? base}) async {
    if (failing) throw const ServerException(503);
    return _real.work(key, base: base);
  }
}

void main() {
  Future<void> pumpScreen(WidgetTester tester, BooksModel model) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<BooksModel>.value(
        value: model,
        child: const MaterialApp(home: BooksScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the first page renders catalogue cards', (tester) async {
    final model = BooksModel(FakeBookRepository());
    await pumpScreen(tester, model);

    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('Frank Herbert'), findsOneWidget);
    expect(find.text('20 of 24 books'), findsOneWidget);
  });

  testWidgets('typing debounces and searches the server', (tester) async {
    final model = BooksModel(FakeBookRepository());
    await pumpScreen(tester, model);

    await tester.enterText(find.byType(TextField), 'piranesi');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Piranesi'), findsOneWidget);
    expect(find.text('Dune'), findsNothing);
    expect(find.text('1 of 1 books'), findsOneWidget);
  });

  testWidgets('Load more appends the second page', (tester) async {
    // A tall viewport shows the footer without scrolling, so the scroll
    // listener does not fetch page 2 before the button is tapped.
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final model = BooksModel(FakeBookRepository());
    await pumpScreen(tester, model);

    expect(find.textContaining('Load more (4 left)'), findsOneWidget);
    await tester.tap(find.textContaining('Load more'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('24 of 24 books'), findsOneWidget);
    expect(find.text('The Midnight Library'), findsOneWidget);
  });

  testWidgets('a 503 shows the status, Retry and then the list', (
    tester,
  ) async {
    final repo = _FlakyRepo();
    final model = BooksModel(repo);
    await pumpScreen(tester, model);

    expect(find.text('The server answered 503.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repo.failing = false;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Dune'), findsOneWidget);
  });

  testWidgets('the grid appears at 600 px', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final model = BooksModel(FakeBookRepository());
    await pumpScreen(tester, model);

    expect(find.byType(SliverGrid), findsOneWidget);
  });
}
