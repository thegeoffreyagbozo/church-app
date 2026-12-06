import 'package:church_app/features/hymnal/presentation/hymn_page.dart';
import 'package:church_app/features/settings/domain/reading_settings.dart';
import 'package:content_db/content_db.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

import '../../helpers/test_app.dart';

void main() {
  late ContentDatabase db;
  setUp(() async => db = await sampleDatabase(protectedHymn: true));
  tearDown(() => db.close());

  testWidgets(
    'a protected hymn in a section list shows the dialog, not a page',
    (tester) async {
      await pumpApp(tester, db, location: '/section/section-hymns');
      await tester.scrollUntilVisible(find.text('A Protected Hymn'), 200);
      expect(
        find.text('Words held by a living writer'),
        findsOneWidget,
      );
      expect(find.text('IN YOUR HYMN BOOK'), findsOneWidget);

      await tester.tap(find.text('A Protected Hymn'));
      await tester.pumpAndSettle();

      expect(find.text('Protected by copyright'), findsOneWidget);
      expect(
        find.text(
          'Hymn 99 · A Protected Hymn. Its words can\'t be shown in the app. '
          'Please sing it from your hymn book.',
        ),
        findsOneWidget,
      );
      expect(find.byType(HymnPage), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Protected by copyright'), findsNothing);
      expect(await ContentCatalog(db).recentlyOpened(), isEmpty);
    },
  );

  testWidgets(
    'Go on a protected number shows the dialog and keeps the search',
    (tester) async {
      await pumpApp(tester, db);
      await tester.enterText(find.byType(TextField), '99');
      await tester.pumpAndSettle();
      expect(find.text('IN YOUR HYMN BOOK'), findsOneWidget);

      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();

      expect(find.text('Protected by copyright'), findsOneWidget);
      expect(find.byType(HymnPage), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, '99'), findsOneWidget);
    },
  );

  testWidgets('a protected hymn found by its first line shows the dialog', (
    tester,
  ) async {
    await pumpApp(tester, db);
    await tester.enterText(find.byType(TextField), 'held by a living writer');
    await tester.pumpAndSettle();
    expect(find.text('IN YOUR HYMN BOOK'), findsOneWidget);

    await tester.tap(find.text('A Protected Hymn'));
    await tester.pumpAndSettle();
    expect(find.text('Protected by copyright'), findsOneWidget);
  });

  testWidgets('an also-sung-to chip for a protected hymn shows the dialog', (
    tester,
  ) async {
    useTallScreen(tester);
    await pumpApp(
      tester,
      db,
      location: '/hymn/hymn-1',
      settings: const ReadingSettings(
        theme: ReadingTheme.paper,
        hymnView: HymnViewMode.chorister,
      ),
    );
    await tester.tap(find.textContaining('Test Tune'));
    await tester.pumpAndSettle();
    expect(find.text('Protected by copyright'), findsOneWidget);
    expect(find.byType(HymnPage), findsOneWidget);
  });

  testWidgets('reaching a protected hymn page shows the message, no words', (
    tester,
  ) async {
    await pumpApp(tester, db, location: '/hymn/hymn-99');
    expect(find.text('A Protected Hymn'), findsOneWidget);
    expect(find.text('A. Living Writer, 1950-'), findsOneWidget);
    expect(
      find.textContaining('Please sing it from your hymn book'),
      findsOneWidget,
    );
    expect(await ContentCatalog(db).recentlyOpened(), isEmpty);
  });

  testWidgets('a hymn whose music is protected says so in the Music view', (
    tester,
  ) async {
    await db.customStatement(
      "UPDATE hymns SET music_shown = 0 WHERE id = 'hymn-2'",
    );
    await pumpApp(
      tester,
      db,
      location: '/hymn/hymn-2',
      settings: const ReadingSettings(
        theme: ReadingTheme.paper,
        hymnView: HymnViewMode.chorister,
      ),
    );
    expect(
      find.text('The music for this hymn is under copyright.'),
      findsOneWidget,
    );
    expect(find.text('Music for this hymn is coming.'), findsNothing);
  });
}
