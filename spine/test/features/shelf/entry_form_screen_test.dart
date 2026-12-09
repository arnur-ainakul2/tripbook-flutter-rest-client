import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:spine/features/books/fake_book_repository.dart';
import 'package:spine/features/shelf/entry_form_screen.dart';
import 'package:spine/features/shelf/fake_shelf_repository.dart';
import 'package:spine/features/shelf/reading_entry.dart';
import 'package:spine/features/shelf/reading_status.dart';
import 'package:spine/features/shelf/shelf_model.dart';

void main() {
  Future<void> pumpForm(WidgetTester tester, ReadingEntry entry) async {
    final model = ShelfModel(
      FakeShelfRepository(seed: const <ReadingEntry>[]),
      FakeBookRepository(),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<ShelfModel>.value(
        value: model,
        child: MaterialApp(home: EntryFormScreen(entry: entry)),
      ),
    );
    await tester.pump();
  }

  testWidgets('progress above the catalogue page count is rejected', (
    tester,
  ) async {
    final entry = ReadingEntry.fromBook(
      FakeBookRepository.seed.first,
      status: ReadingStatus.reading,
    ).copyWith(progress: 500);
    await pumpForm(tester, entry);

    await tester.tap(find.text('Save reading'));
    await tester.pump();

    expect(find.text('Only 412 pages in this book'), findsOneWidget);
  });

  testWidgets('a finished book must be read to the last page', (tester) async {
    final entry = ReadingEntry.fromBook(
      FakeBookRepository.seed.first,
      status: ReadingStatus.finished,
    ).copyWith(progress: 100);
    await pumpForm(tester, entry);

    await tester.tap(find.text('Save reading'));
    await tester.pump();

    expect(find.text('A finished book is read to page 412'), findsOneWidget);
  });

  testWidgets('a want-to-read row may leave pages empty', (tester) async {
    final model = ShelfModel(
      FakeShelfRepository(seed: const <ReadingEntry>[]),
      FakeBookRepository(),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<ShelfModel>.value(
        value: model,
        child: MaterialApp(
          home: EntryFormScreen(book: FakeBookRepository.seed.first),
        ),
      ),
    );
    await tester.pump();

    final saveButton = find.widgetWithText(FilledButton, 'Add to shelf');
    await tester.ensureVisible(saveButton);
    await tester.pump();
    await tester.tap(saveButton);
    await tester.pump();
    // The fake catalogue joins the new row before the form closes.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Pages read is required'), findsNothing);
    expect(model.entries, hasLength(1));
    expect(model.entries.single.progress, 0);
  });
}
