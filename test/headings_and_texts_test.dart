// Section headings as chord sites write them ("[Chorus]", "Verse 2:"), and
// the editor in another language.

import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('section headings', () {
    test('in brackets, on a line of their own', () {
      expect(sectionHeading('[Chorus]'), 'Chorus');
      expect(sectionHeading('[Verse 1]'), 'Verse 1');
      expect(sectionHeading('[Pre-Chorus]'), 'Pre-Chorus');
      expect(sectionHeading('  [Bridge]  '), 'Bridge');
      expect(sectionHeading('[Chorus x2]'), 'Chorus x2');
    });

    test('a chord in brackets is still a chord', () {
      for (final line in ['[G]', '[Am7]', '[N.C.]', '[G7alt]', '[(G)]']) {
        expect(sectionHeading(line), isNull, reason: line);
      }
    });

    test('written plainly', () {
      const headings = {
        'Verse 2:': 'Verse 2',
        'CHORUS': 'CHORUS',
        'Chorus': 'Chorus',
        'Bridge x2': 'Bridge x2',
        'Chorus (repeat)': 'Chorus (repeat)',
        'Repeat chorus': 'Repeat chorus',
        '(Chorus)': 'Chorus',
        '*Chorus*': 'Chorus',
        '-- Intro --': 'Intro',
        'Verse 1 (soft):': 'Verse 1 (soft)',
        'Outro.': 'Outro',
      };
      for (final MapEntry(key: line, value: name) in headings.entries) {
        expect(sectionHeading(line), name, reason: line);
      }
    });

    test('in other languages', () {
      for (final line in [
        'Pallavi:',
        'Anupallavi',
        'Charanam 2',
        'Estribillo',
        'Coro:',
        'Refrão:',
        'Strophe 1',
        'Couplet:',
      ]) {
        expect(sectionHeading(line), isNotNull, reason: line);
      }
    });

    test('stanzas, and the parts of Indian songs', () {
      const headings = {
        'Stanza 1:': 'Stanza 1',
        'Stanza': 'Stanza',
        '[Stanza 2]': 'Stanza 2',
        'Mukhda': 'Mukhda',
        'Antara 1:': 'Antara 1',
        'Sthayi': 'Sthayi',
        'Sanchari:': 'Sanchari',
      };
      for (final MapEntry(key: line, value: name) in headings.entries) {
        expect(sectionHeading(line), name, reason: line);
      }
      expect(sectionHeading('Stanza of love and light'), isNull);
    });

    test('every ChordPro section', () {
      String? labelOf(String line) => parseChordPro(line).singleOrNull?.label;
      expect(labelOf('{sov}'), 'Verse');
      expect(labelOf('{start_of_verse: Verse 2}'), 'Verse 2');
      expect(labelOf('{soc}'), 'Chorus');
      expect(labelOf('{sob}'), 'Bridge');
      expect(labelOf('{start_of_bridge}'), 'Bridge');
      expect(labelOf('{start_of_intro}'), 'Intro');
      expect(labelOf('{start_of_stanza: Stanza 3}'), 'Stanza 3');
      // Section ends show nothing.
      expect(parseChordPro('{eov}\n{eoc}\n{end_of_bridge}'), isEmpty);
    });

    test('lyrics that start with a section name are lyrics', () {
      for (final line in [
        'Amazing grace',
        'Chorus of angels singing',
        'Bridge over troubled water',
        'Intro to love',
        'Verses of the day',
        'Break free',
        'Solo tonight',
        'Go',
      ]) {
        expect(sectionHeading(line), isNull, reason: line);
      }
    });

    test('read as labels, like {c: Chorus}', () {
      final lines = parseChordPro(
        '[Verse 1]\nG   C\nGo on\n\nChorus:\n[G]Sing [C]out',
      );
      expect(lines.map((l) => l.type), [
        LineType.label,
        LineType.chordsOver,
        LineType.empty,
        LineType.label,
        LineType.lyric,
      ]);
      expect(lines.first.label, 'Verse 1');
      expect(lines[3].label, 'Chorus');
    });

    test('a heading under a chord line is not its words', () {
      final lines = parseChordPro('G   C\nChorus:\n[G]Sing');
      expect(lines[0].type, LineType.chordsOver);
      expect(lines[0].lyric, '');
      expect(lines[1].label, 'Chorus');
    });

    test('never transposed, never counted for the key', () {
      expect(transposeChord('Chorus', 2), 'Chorus');
      expect(transposeChord('Bridge', 2), 'Bridge');
      expect(transposeChord('Ending', 2), 'Ending');
      // Chords still are, with any kind written after the root.
      expect(transposeChord('Gsus', 2), 'Asus');
      expect(transposeChord('Ebmaj7', 2), 'Fmaj7');
      expect(transposeChord('Dalt', 2), 'Ealt');
      expect(transposeChord('Am', 2), 'Bm');
      // [Chorus] once counted as a C chord.
      expect(detectKey('[Chorus]\n[G]a [D]b [Em]c [C]d [G]e'), 'G');
    });

    test('coloured as labels in a text field, and not chord lines', () {
      const text = '[Chorus]\nG   C\nVerse 2:';
      final kinds = {
        for (final r in sheetRuns(text)) text.substring(r.start, r.end): r.kind,
      };
      expect(kinds['[Chorus]'], SheetRunKind.label);
      expect(kinds['Verse 2:'], SheetRunKind.label);
      expect(kinds['G   C'], SheetRunKind.chordLine);
    });

    test('SongSheet: a heading takes no chords', () {
      final sheet = SongSheet.parse(
        '[Chorus]\n[G]Sing',
        measure: (s) => s.length.toDouble(),
      );
      expect(sheet.lines.first.isBlankOrLabel, isTrue);
      expect(sheet.lines.last.chords, {0: 'G'});
    });

    testWidgets('shown as labels, not tappable chords', (tester) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChordSheetView(
              song: '[Chorus]\n[G]Sing out\nVerse 2:\n[C]Again',
              transpose: 2,
              onChordTap: tapped.add,
            ),
          ),
        ),
      );
      expect(find.text('CHORUS'), findsOneWidget);
      expect(find.text('VERSE 2'), findsOneWidget);
      expect(find.textContaining('horus'), findsNothing);
      await tester.tap(find.textContaining('A').first);
      expect(tapped, ['A']);
    });
  });

  group('the editor in another language', () {
    const spanish = ChordSheetEditorTexts(
      done: 'Listo',
      lineBelow: 'Línea abajo',
      deleteLine: 'Borrar esta línea',
      lineDeleted: 'Línea borrada',
      undo: 'Deshacer',
      addLine: 'Añadir una línea',
      boxHint: 'Letra, con acordes',
      startTyping: 'Toca aquí para empezar.',
    );

    Future<TextEditingController> pumpEditor(
      WidgetTester tester,
      String text,
    ) async {
      final song = TextEditingController(text: text);
      addTearDown(song.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChordSheetEditor(
                controller: song,
                hint: null,
                texts: spanish,
              ),
            ),
          ),
        ),
      );
      return song;
    }

    testWidgets('every button, message and hint', (tester) async {
      final song = await pumpEditor(tester, 'G   C\nGo on');
      expect(find.text('Añadir una línea'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('line 0')));
      await tester.pumpAndSettle();
      expect(find.text('Listo'), findsOneWidget);
      expect(find.text('Línea abajo'), findsOneWidget);
      expect(find.byTooltip('Borrar esta línea'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.text('Letra, con acordes'), findsOneWidget);

      await tester.tap(find.byTooltip('Borrar esta línea'));
      await tester.pumpAndSettle();
      expect(find.text('Línea borrada'), findsOneWidget);
      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();
      expect(song.text, '');

      // No English left.
      for (final english in ['Done', 'Line below', 'Add a line', 'Undo']) {
        expect(find.text(english), findsNothing, reason: english);
      }
    });

    testWidgets('an empty song', (tester) async {
      await pumpEditor(tester, '');
      expect(find.text('Toca aquí para empezar.'), findsOneWidget);
    });
  });
}
