import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:spine/core/api/api_exception.dart';
import 'package:spine/features/books/fake_book_repository.dart';
import 'package:spine/features/shelf/fake_shelf_repository.dart';
import 'package:spine/features/shelf/reading_entry.dart';
import 'package:spine/features/shelf/shelf_model.dart';
import 'package:spine/features/shelf/shelf_repository.dart';
import 'package:spine/features/shelf/shelf_screen.dart';

class _FailingShelfRepo implements ShelfRepository {
  @override
  Future<ShelfSnapshot> getAll() async => throw const ServerException(503);

  @override
  Future<ReadingEntry> getById(String id) async =>
      throw const ServerException(503);

  @override
  Future<ReadingEntry> create(ReadingEntry entry) async =>
      throw const ServerException(503);

  @override
  Future<ReadingEntry> update(ReadingEntry entry) async =>
      throw const ServerException(503);

  @override
  Future<void> delete(String id) async => throw const ServerException(503);
}

void main() {
  Future<void> pumpShelf(
    WidgetTester tester,
    ShelfModel model, {
    VoidCallback? onExplore,
  }) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<ShelfModel>.value(
        value: model,
        child: MaterialApp(home: ShelfScreen(onExplore: onExplore)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
  }

  testWidgets('the shelf renders rows joined with the catalogue', (
    tester,
  ) async {
    final model = ShelfModel(FakeShelfRepository(), FakeBookRepository());
    await pumpShelf(tester, model);

    expect(find.text('My shelf'), findsOneWidget);
    expect(find.text('Dune'), findsOneWidget);
    expect(find.text('Piranesi'), findsOneWidget);
    expect(find.textContaining('292 left'), findsOneWidget);
  });

  testWidgets('an empty shelf offers Find a book', (tester) async {
    var explore = 0;
    final model = ShelfModel(
      FakeShelfRepository(seed: const <ReadingEntry>[]),
      FakeBookRepository(),
    );
    await pumpShelf(tester, model, onExplore: () => explore++);

    expect(find.text('Your shelf is empty'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Find a book'));
    expect(explore, 1);
  });

  testWidgets('a 503 shows the status and Retry', (tester) async {
    final model = ShelfModel(_FailingShelfRepo(), FakeBookRepository());
    await pumpShelf(tester, model);

    expect(find.text('The server answered 503.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('the shelf turns into a two-column grid at 600 px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final model = ShelfModel(FakeShelfRepository(), FakeBookRepository());
    await pumpShelf(tester, model);

    expect(find.byType(GridView), findsOneWidget);
  });
}
