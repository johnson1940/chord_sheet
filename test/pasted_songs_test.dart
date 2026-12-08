// Songs as people paste them: from websites, Word, notes apps and other
// phones. Line breaks, invisible characters and chord-site notation that
// once made every chord after the first lines show as plain words.

import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const song = 'G        C\nAmazing grace\nD        G\nHow sweet the sound';

int chordLines(String text) =>
    parseChordPro(text).where((l) => l.type == LineType.chordsOver).length;

void main() {
  group('every kind of line break', () {
    final breaks = {
      'Windows \\r\\n': '\r\n',
      'old Mac \\r': '\r',
      'line separator U+2028': '\u2028',
      'paragraph separator U+2029': '\u2029',
      'Word soft break \\v': '\v',
      'NEL U+0085': '\u0085',
      'form feed': '\f',
    };
    for (final MapEntry(key: name, value: br) in breaks.entries) {
      test(name, () {
        final text = song.replaceAll('\n', br);
        expect(chordLines(text), 2);
        expect(plainLyrics(text), 'Amazing grace\nHow sweet the sound');
      });
    }

    test('mixed: a normal break first, then U+2028 (the reported song)', () {
      const text =
          'G        C\nAmazing grace\u2028D        G\u2028How sweet the sound';
      final lines = parseChordPro(text);
      expect(lines.map((l) => l.type), [
        LineType.chordsOver,
        LineType.chordsOver,
      ]);
      expect(lines[1].lyric, 'How sweet the sound');
      expect(lines[1].marks.map((m) => m.text), ['D', 'G']);
    });

    test('directives and the key', () {
      const text = '{title: Grace}\r{key: D}\u2028[D]Hi';
      final info = SongInfo.of(text);
      expect(info.title, 'Grace');
      expect(info.key, 'D');
      expect(chordsOverLyricsToChordPro('G  C\u2028Go on'), '[G]Go [C]on');
    });
  });

  group('invisible characters next to chords', () {
    for (final (name, ch) in [
      ('zero-width space', '\u200B'),
      ('zero-width joiner', '\u200D'),
      ('word joiner', '\u2060'),
      ('byte order mark', '\uFEFF'),
    ]) {
      test(name, () {
        final text = song.replaceAll('C\n', 'C$ch\n').replaceFirst('D', 'D$ch');
        expect(chordLines(text), 2);
        expect(parseChordPro(text).first.marks.map((m) => m.text), ['G', 'C']);
      });
    }

    test('but kept in the words, where scripts need them', () {
      // Malayalam and emoji use the zero-width joiner.
      const words = 'അവന്\u200D 👨\u200D👩\u200D👧';
      final line = parseChordPro('G\n$words').single;
      expect(line.lyric, words);
    });
  });

  group('chord-site notation', () {
    test('chords', () {
      for (final chord in [
        '(G)', 'Am(maj7)', 'A7(b9)', 'C°', 'C°7', 'Bø', 'Bø7', 'A+', //
        'G6/9', 'Cadd9(no3)', 'Dsus', 'G7sus4', 'Cmaj7#11',
      ]) {
        expect(isChordToken(chord), isTrue, reason: chord);
      }
      expect(isChordLine('(G)   Am(maj7)   C°   G6/9'), isTrue);
    });

    test('marks', () {
      for (final line in [
        '|: G  C :|',
        'G  C  D  (2x)',
        'G  C  2x',
        'G  %  C  ||',
        'Am  F  (X4)',
      ]) {
        expect(isChordLine(line), isTrue, reason: line);
      }
    });

    test('transposed', () {
      expect(transposeChord('(G)', 2), '(A)');
      expect(transposeChord('Am(maj7)', 2), 'Bm(maj7)');
      expect(transposeChord('G6/9', 2), 'A6/9');
      expect(transposeChord('C°', 2), 'D°');
      expect(transposeChord('(D/F#)', 2), '(E/G#)');
    });

    test('count for the key', () {
      expect(detectKey('[Am]a [(F)]b [B°]c [E7]d [Am]e'), 'Am');
    });

    test('words are still words', () {
      for (final line in [
        'Go',
        'Do it',
        'Add it up',
        'A+ grade',
        'Be (2x)',
        '(x2)', // a repeat with no chord
        '2x',
        'Bed of roses',
      ]) {
        expect(isChordLine(line), isFalse, reason: line);
      }
    });
  });

  test('ChordTextController colours chord lines after any line break', () {
    const text = 'G   C\u2028Go on\r\nD   G\rHome';
    final runs = sheetRuns(text);
    // The runs cover the whole text, in order.
    expect(runs.first.start, 0);
    expect(runs.last.end, text.length);
    for (var i = 1; i < runs.length; i++) {
      expect(runs[i].start, runs[i - 1].end);
    }
    final chordLineRuns = [
      for (final r in runs)
        if (r.kind == SheetRunKind.chordLine) text.substring(r.start, r.end),
    ];
    expect(chordLineRuns, ['G   C', 'D   G']);
  });

  test('SongSheet reads chords after any line break', () {
    final sheet = SongSheet.parse(
      'G   C\u2028Go on\rD   G\rHome',
      measure: (s) => s.length.toDouble(),
    );
    expect(sheet.lines.map((l) => l.chords), [
      {0: 'G', 4: 'C'},
      {0: 'D', 4: 'G'},
    ]);
  });

  testWidgets('ChordSheetView: every chord is a chord, tappable', (
    tester,
  ) async {
    final tapped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChordSheetView(
            song: 'G        C\nAmazing grace\u2028D        Em\u2028How sweet\u200B',
            onChordTap: tapped.add,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Em'));
    expect(tapped, ['Em']);
  });

  testWidgets('ChordSheetEditor opens a chord line with its words', (
    tester,
  ) async {
    final text = TextEditingController(
      text: 'G        C\nAmazing grace\u2028D        Em\u2028How sweet',
    );
    addTearDown(text.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ChordSheetEditor(controller: text),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('line 2')));
    await tester.pumpAndSettle();
    final box = tester.widget<TextField>(find.byType(TextField));
    expect(box.controller!.text, 'D        Em\nHow sweet');
  });
}
