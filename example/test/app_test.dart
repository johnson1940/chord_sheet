import 'package:chord_sheet_example/main.dart';
import 'package:chord_sheet_example/songs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens every screen of the example on a phone-sized screen and uses its
/// controls, so a broken screen fails here rather than on a device.
void main() {
  late SongLibrary library;

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 x 780
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    library = SongLibrary.withSamples();
    await tester.pumpWidget(ExampleApp(library: library));
  }

  Future<void> openSong(WidgetTester tester, String title) async {
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String item) async {
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  testWidgets('library: keys given and guessed, search by words', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Amazing Grace'), findsOneWidget);
    // No {key:}: guessed from all the chords. It opens on Em but is in G.
    expect(find.textContaining('Key G (guessed)'), findsOneWidget);
    expect(find.textContaining('Key Am (guessed)'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'lantern');
    await tester.pump();
    expect(find.text('Harbour Lights'), findsOneWidget); // "Lanterns on..."
    expect(find.text('Amazing Grace'), findsNothing);
  });

  testWidgets('song: transpose, capo, words only, look, play along', (
    tester,
  ) async {
    await start(tester);
    await openSong(tester, 'Harbour Lights');
    expect(find.text('Key F'), findsWidgets);
    expect(find.textContaining('c: '), findsNothing); // no section chips

    await tester.tap(find.byTooltip('Up a semitone'));
    await tester.pump();
    expect(find.text('Key F# (+1)'), findsOneWidget);
    expect(library.songs[2].transpose, 1); // saved per song

    await tester.tap(find.text('Key F# (+1)')); // back to the key
    await tester.pump();
    await tester.tap(find.byTooltip('Down a semitone'));
    await tester.pump();
    await tester.tap(find.byTooltip('Down a semitone'));
    await tester.pump();
    expect(find.text('Key Eb (-2)'), findsOneWidget);

    await tester.tap(find.text('Capo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Capo 3').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('With capo 3, play the C'), findsOneWidget);

    await tester.tap(find.text('Look'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Typed in a monospaced font'));
    await tester.tap(find.text('Show the original chord'));
    await tester.pump();

    await tester.tap(find.byTooltip('Play along'));
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byTooltip('Stop'));
    await tester.pump();

    await tester.tap(find.byTooltip('Words only'));
    await tester.pump();
    expect(find.byTooltip('Show chords'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('song info chips: album, but not section labels', (tester) async {
    await start(tester);
    await openSong(tester, 'Amazing Grace');
    expect(find.text('album: Old Hymns'), findsOneWidget);
    expect(find.text('c: Ending'), findsNothing);
  });

  testWidgets('song: tapping a chord shows it and its key', (tester) async {
    await start(tester);
    await openSong(tester, 'Harbour Lights');
    await tester.tap(
      find.text('Bb ').first,
    ); // chords are drawn with a space after
    await tester.pumpAndSettle();
    expect(find.text('Root Bb, major'), findsOneWidget);
    expect(find.text('In the key of F:'), findsOneWidget);
  });

  testWidgets('edit on the sheet, and as text', (tester) async {
    await start(tester);
    await openSong(tester, 'Amazing Grace');

    await menu(tester, 'Edit on the sheet');
    expect(find.text('Edit on the sheet'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    await menu(tester, 'Edit as text');
    await tester.tap(find.text('Chorus'));
    await tester.tap(find.text('Chords above → [inline]'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final text = library.songs.first.text;
    expect(text, contains('{c: Chorus}'));
    expect(text, contains('[G]Amazing grace'));
  });

  testWidgets('add chords by tapping letters', (tester) async {
    await start(tester);
    await openSong(tester, 'Morning Road');
    await menu(tester, 'Add chords by tapping');

    // The first letter of "Out" already has Em; tap the "t" of "Out".
    await tester.tap(find.text('t').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, 'Am').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('1 line changed'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(library.songs[1].text, contains('[Em]Ou[Am]t on'));
  });

  testWidgets('export: ChordPro measured and by columns, words, info, lines', (
    tester,
  ) async {
    await start(tester);
    await openSong(tester, 'Amazing Grace');
    await menu(tester, 'Export and inspect');

    expect(find.textContaining('[G]Amazing grace'), findsOneWidget);
    await tester.tap(find.text('By columns'));
    await tester.pump();
    for (final tab in ['Words', 'Info', 'Lines']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('chordsOver'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chord lab and the long song', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('Chord lab'));
    await tester.pumpAndSettle();
    expect(find.text('Bb/D → C/E'), findsOneWidget);
    expect(find.text('Key: G'), findsOneWidget);
    expect(find.text('The first chord alone would say Em'), findsOneWidget);

    await tester.tap(find.text('Flats'));
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('A long song in a lazy list'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('A long song in a lazy list'));
    await tester.pumpAndSettle();
    expect(find.textContaining('built lazily'), findsOneWidget);
    await tester.tap(find.byTooltip('Words only'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new song starts empty in the sheet editor', (tester) async {
    await start(tester);
    await tester.tap(find.text('New song'));
    await tester.pumpAndSettle();
    expect(find.text('New song'), findsOneWidget); // the editor's title
  });
}
