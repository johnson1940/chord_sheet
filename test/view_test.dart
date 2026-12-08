import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpView(WidgetTester tester, Widget view) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: view,
      ),
    ),
  ),
);

/// Text showing [chord]: chords are drawn with a space after them, and a
/// transposed one with the original after it, "A (G)".
Finder chord(String chord) => find.byWidgetPredicate((w) {
  if (w is! Text) return false;
  final text = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
  return text == chord || text.startsWith('$chord (');
});

void main() {
  const song =
      '{key: F}\n'
      '{c: Verse}\n'
      'F          Bb\n'
      'Amazing grace how sweet\n'
      '\n'
      '{c: Chorus}\n'
      '[C]How sweet the [F]sound';

  testWidgets('labels, chords over the words, and inline chords', (
    tester,
  ) async {
    await pumpView(tester, const ChordSheetView(song: song));
    expect(find.text('VERSE'), findsOneWidget);
    expect(find.text('CHORUS'), findsOneWidget);
    expect(chord('Bb'), findsOneWidget);
    expect(chord('C'), findsOneWidget);
    expect(find.textContaining('Amazing'), findsOneWidget);
  });

  testWidgets('transposed chords are spelled as their key does', (
    tester,
  ) async {
    // F up a tone is G: Bb becomes C, C becomes D.
    final tapped = <String>[];
    await pumpView(
      tester,
      ChordSheetView(song: song, transpose: 2, onChordTap: tapped.add),
    );
    expect(chord('C'), findsOneWidget);
    expect(chord('D'), findsOneWidget);
    expect(chord('Bb'), findsNothing);
    await tester.tap(chord('D'));
    expect(tapped, ['D']);

    // Down a semitone from F is E: Bb is A, C is B, and no flats.
    await pumpView(tester, const ChordSheetView(song: song, transpose: -1));
    expect(chord('A'), findsOneWidget);
    expect(chord('B'), findsOneWidget);
  });

  testWidgets('words only: no chords, no lines of only chords', (tester) async {
    await pumpView(
      tester,
      const ChordSheetView(
        song: '{c: Intro}\n| G | C | x2\n[G]Amazing [C]grace',
        showChords: false,
      ),
    );
    expect(chord('G'), findsNothing);
    expect(chord('C'), findsNothing);
    expect(find.textContaining('Amazing'), findsOneWidget);
    expect(find.text('INTRO'), findsOneWidget);
  });

  testWidgets('a highlighted chord is marked', (tester) async {
    await pumpView(
      tester,
      const ChordSheetView(
        song: '[G]Amazing [C]grace',
        highlight: (line: 0, chord: 1),
      ),
    );
    final lit = find.byKey(const ValueKey('highlight'));
    expect(lit, findsOneWidget);
    // Drawn behind the chord, in the same stack.
    final stack = find.ancestor(of: lit, matching: find.byType(Stack)).first;
    expect(find.descendant(of: stack, matching: chord('C')), findsOneWidget);
    expect(find.descendant(of: stack, matching: chord('G')), findsNothing);
  });

  testWidgets('pinch to zoom, within the limits', (tester) async {
    final sizes = <double>[];
    await pumpView(
      tester,
      ChordSheetView(
        song: '[G]Amazing grace\nhow sweet',
        maxFontSize: 30,
        onFontSizeChanged: sizes.add,
      ),
    );
    double size() => tester
        .widget<ChordSheetLine>(find.byType(ChordSheetLine).first)
        .fontSize;
    expect(size(), 18);

    final at = tester.getCenter(find.text('how sweet'));
    final a = await tester.startGesture(at - const Offset(40, 0), pointer: 7);
    final b = await tester.startGesture(at + const Offset(40, 0), pointer: 8);
    await a.moveBy(const Offset(-40, 0));
    await b.moveBy(const Offset(40, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pump();
    expect(size(), 30); // twice the size, but no more than the most
    expect(sizes.last, 30);
  });

  testWidgets('no pinching when it is off', (tester) async {
    await pumpView(
      tester,
      const ChordSheetView(song: 'how sweet', pinchToZoom: false),
    );
    expect(find.byType(PinchZoom), findsNothing);
  });

  test('lyricsOnly leaves out the chords', () {
    final lines = lyricsOnly(parseChordPro('| G | C |\n[G]Amazing [C]grace'));
    expect(lines, hasLength(1));
    expect(lines.single.segments.every((s) => s.chord.isEmpty), isTrue);
  });
}
