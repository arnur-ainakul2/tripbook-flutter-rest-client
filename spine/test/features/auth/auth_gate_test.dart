import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spine/features/auth/auth_model.dart';
import 'package:spine/features/auth/fake_auth_repository.dart';
import 'package:spine/features/books/books_model.dart';
import 'package:spine/features/books/fake_book_repository.dart';
import 'package:spine/features/shelf/fake_shelf_repository.dart';
import 'package:spine/features/shelf/shelf_model.dart';

import '../../support/fake_secure_store.dart';
import '../../support/test_app.dart';

void main() {
  testWidgets(
    'the auth gate opens the shell after a token and back on sign out',
    (tester) async {
      final store = FakeSecureStore();
      final auth = AuthModel(const FakeAuthRepository(), store);
      final repository = FakeBookRepository();
      final books = BooksModel(repository);
      final shelf = ShelfModel(FakeShelfRepository(), repository);

      await tester.pumpWidget(
        testApp(auth: auth, books: books, shelf: shelf, repository: repository),
      );
      await tester.pump();

      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Your personal reading shelf.'), findsOneWidget);

      // `signIn` waits on a 350 ms timer; under `testWidgets` the clock only
      // moves while pumping, so the future must be started before the pump.
      final signingIn = auth.signIn('arnur@example.com', 'password123');
      await tester.pump(const Duration(milliseconds: 400));
      await signingIn;
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('Explore'), findsWidgets);
      expect(store.token, isNotNull);

      // The other tabs are built but offstage; tap the shelf to prove the
      // shell columns and the joined rows are alive.
      await tester.tap(find.text('Shelf'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('My shelf'), findsOneWidget);
      expect(find.text('Dune'), findsOneWidget);

      await auth.signOut();
      await tester.pump();

      expect(find.text('Sign in'), findsOneWidget);
      expect(store.token, isNull);
    },
  );

  testWidgets('a stored token opens the shell on the first frame', (
    tester,
  ) async {
    final store = FakeSecureStore(token: 'kept-token');
    final auth = AuthModel(const FakeAuthRepository(), store, signedIn: true);
    final repository = FakeBookRepository();
    final books = BooksModel(repository);
    final shelf = ShelfModel(FakeShelfRepository(), repository);

    await tester.pumpWidget(
      testApp(auth: auth, books: books, shelf: shelf, repository: repository),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Sign in'), findsNothing);
    expect(find.text('Explore'), findsWidgets);
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Spine');
  });
}
