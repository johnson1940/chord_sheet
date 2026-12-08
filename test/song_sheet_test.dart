import 'package:flutter_test/flutter_test.dart';

import 'package:chord_sheet/chord_sheet.dart';

/// Every letter the same width, so columns and letters line up.
double mono(String text) => text.length.toDouble();

SongSheet sheet(String content) => SongSheet.parse(content, measure: mono);

void main() {
  const song =
      '{c: Verse 1}\n'
      'Amazing grace how sweet the sound\n'
      'That saved a wretch like me\n'
      '\n'
      '| G  D | x2';

  test('nothing changed: the song comes back exactly as it was', () {
    const messy =
        'G       C\n'
        'Amazing grace   \n'
        '[G]Inline  [D/F#]chords\n'
        '\n'
        '{soc}\n'
        'Plain words';
    expect(sheet(messy).text, messy);
    expect(sheet(song).text, song);
  });

  test('which lines can take chords', () {
    final lines = sheet(song).lines;
    expect(
      [for (final l in lines) l.canHoldChords],
      [
        false, // label
        true,
        true,
        false, // blank
        false, // chords only
      ],
    );
    expect(lines[1].words, 'Amazing grace how sweet the sound');
  });

  test('chords added to lyrics go on the tapped letters', () {
    final s = sheet(song)
        .withChord(1, 0, 'G')
        .withChord(1, 10, 'C')
        .withChord(1, 33, 'D');
    expect(s.text.split('\n'), [
      '{c: Verse 1}',
      '[G]Amazing gr[C]ace how sweet the sound[D]',
      'That saved a wretch like me', // untouched
      '',
      '| G  D | x2',
    ]);
    // And the song screen reads them back on those letters.
    final parsed = parseChordPro(s.text)[1];
    expect(
      [for (final seg in parsed.segments) (seg.chord, seg.text)],
      [('G', 'Amazing gr'), ('C', 'ace how sweet the sound'), ('D', '')],
    );
  });

  test('a chord can be changed, moved and removed', () {
    var s = sheet('[G]Amazing [C]grace');
    expect(s.lines.single.chords, {0: 'G', 8: 'C'});

    s = s.withChord(0, 8, 'Am7');
    expect(s.text, '[G]Amazing [Am7]grace');

    s = s.moveChord(0, 8, 10);
    expect(s.text, '[G]Amazing gr[Am7]ace');

    s = s.withChord(0, 0, null);
    expect(s.text, 'Amazing gr[Am7]ace');
  });

  test('a chord after the words keeps its distance', () {
    final s = sheet('Hallelujah').withChord(0, 13, 'G');
    expect(s.text, 'Hallelujah   [G]');
  });

  test('chords typed above the words: converted only when changed', () {
    const typed =
        'F           Bb     F  Bb\n'
        'Krooshadhil Yeishu marichu\n'
        'F                     Bb\n'
        'Jeevippadhu njaanalla, Yeishu';
    final s = sheet(typed);
    expect(s.lines, hasLength(2));
    expect(s.lines.first.words, 'Krooshadhil Yeishu marichu');
    expect(s.lines.first.chords, {0: 'F', 12: 'Bb', 19: 'F', 22: 'Bb'});

    final changed = s.withChord(0, 12, 'Gm');
    expect(changed.text.split('\n'), [
      '[F]Krooshadhil [Gm]Yeishu [F]mar[Bb]ichu',
      'F                     Bb', // the other line stays as typed
      'Jeevippadhu njaanalla, Yeishu',
    ]);
  });

  test('the chords used, most used first', () {
    final s = sheet(
      '[G]Amazing [C]grace how [G]sweet\n'
      '| D  G | Em\n'
      '[D]That saved',
    );
    expect(s.chordsUsed, ['G', 'D', 'C', 'Em']);
    expect(sheet('No chords yet').chordsUsed, isEmpty);
  });

  test('chords in a key', () {
    expect(chordsInKey('G'), ['G', 'Am', 'Bm', 'C', 'D', 'Em', 'F#dim']);
    expect(chordsInKey('F'), ['F', 'Gm', 'Am', 'Bb', 'C', 'Dm', 'Edim']);
    expect(chordsInKey('Am'), ['Am', 'Bdim', 'C', 'Dm', 'Em', 'E', 'F', 'G']);
    expect(chordsInKey(''), isEmpty);
  });

  test('chord names split into root and type', () {
    expect(splitChord('F#m7'), (root: 'F#', suffix: 'm7'));
    expect(splitChord('Bbsus4'), (root: 'Bb', suffix: 'sus4'));
    expect(splitChord('G'), (root: 'G', suffix: ''));
    expect(splitChord('x2'), isNull);
    for (final t in chordTypes) {
      expect(isChordToken('C${t.suffix}'), isTrue, reason: t.name);
    }
  });

  test('lines of chords only: changed, added to, and gone when emptied', () {
    const song = 'Amazing grace\n| G   D | x2\n\n{c: Chorus}\nThe sound';
    var s = sheet(song);
    final row = s.lines[1];
    expect(row.isChordRow, isTrue);
    expect(row.row, ['|', 'G', 'D', '|', 'x2']);
    expect(s.chordsUsed, ['G', 'D']);

    s = s.withRowChord(1, 2, 'A'); // D -> A
    expect(
      s.text,
      'Amazing grace\n|   G   A   |   x2\n\n{c: Chorus}\nThe sound',
    );
    s = s.withRowChord(1, 5, 'Em'); // added after the last
    expect(s.lines[1].row, ['|', 'G', 'A', '|', 'x2', 'Em']);
    // Without chords, the line goes (bar marks alone mean nothing).
    s = s
        .withRowChord(1, 5, null)
        .withRowChord(1, 2, null)
        .withRowChord(1, 1, null);
    expect(s.text, 'Amazing grace\n\n{c: Chorus}\nThe sound');
  });

  test('a new line of chords between parts, and at the end', () {
    var s = sheet('Amazing grace\n\n{c: Chorus}\nThe sound');
    s = s.insertRow(1, 'D').withRowChord(1, 1, 'D7');
    s = s.insertRow(s.lines.length, 'G');
    expect(s.text, 'Amazing grace\nD   D7\n\n{c: Chorus}\nThe sound\nG');
    // Read back: the chords stay on lines of their own.
    final again = sheet(s.text);
    expect(again.lines[1].row, ['D', 'D7']);
    expect(again.lines.last.row, ['G']);
    expect(again.lines.first.words, 'Amazing grace');
  });
}
