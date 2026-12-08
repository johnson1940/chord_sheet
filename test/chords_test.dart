import 'package:flutter_test/flutter_test.dart';

import 'package:chord_sheet/chord_sheet.dart';

void main() {
  group('transposeChord', () {
    test('moves sharps and keeps flats as flats', () {
      expect(transposeChord('G', 2), 'A');
      expect(transposeChord('Bb', 2), 'C');
      expect(transposeChord('Eb', 1), 'E');
      expect(transposeChord('Ab', -1), 'G');
    });

    test('handles slash chords and suffixes', () {
      expect(transposeChord('G/B', 2), 'A/C#');
      expect(transposeChord('Am7', 3), 'Cm7');
    });

    test('leaves unknown chords alone', () {
      expect(transposeChord('N.C.', 5), 'N.C.');
    });
  });

  group('key-aware transposing', () {
    // Plays the chords of a song in [key] transposed by [steps], spelled for the new key.
    List<String> play(String key, List<String> chords, int steps) {
      final spelling = spellingForKey(transposeKey(key, steps));
      return [
        for (final c in chords) transposeChord(c, steps, spelling: spelling),
      ];
    }

    test('song in F', () {
      expect(transposeKey('F', 2), 'G');
      expect(play('F', ['F', 'Bb', 'C7', 'Dm'], 2), ['G', 'C', 'D7', 'Em']);
      expect(transposeKey('F', -2), 'Eb');
      expect(play('F', ['F', 'Bb', 'C7', 'Dm'], -2), ['Eb', 'Ab', 'Bb7', 'Cm']);
    });

    test('flat keys get flats, sharp keys get sharps', () {
      expect(transposeKey('D', 1), 'Eb');
      expect(play('D', ['D', 'G', 'A', 'Bm'], 1), ['Eb', 'Ab', 'Bb', 'Cm']);
      expect(transposeKey('Bb', 1), 'B');
      expect(play('Bb', ['Bb', 'Eb', 'F', 'Gm'], 1), ['B', 'E', 'F#', 'G#m']);
    });

    test('minor keys and slash chords', () {
      expect(transposeKey('Am', 1), 'Bbm');
      expect(transposeKey('Em', 2), 'F#m');
      expect(play('G', ['G/B', 'D/F#'], -2), ['F/A', 'C/E']);
    });

    test('key is guessed when not entered', () {
      expect(detectKey('{c: Verse}\n[Am7]Hello [G]world'), 'Am');
      expect(detectKey('[Bbmaj7]Hi'), 'Bb');
      expect(detectKey('no chords'), '');
    });
  });

  group('detectKey looks at all the chords', () {
    test('a song that opens away from its home chord', () {
      // In G, opening on Em (vi) or C (IV).
      expect(detectKey('[Em]a [C]b [G]c [D]d\n[Em]a [C]b [G]c [D]d [G]e'), 'G');
      expect(detectKey('[C]a [D]b [G]c [Em]d [C]e [D]f [G]g'), 'G');
      // ii-V-I in C, with sevenths.
      expect(detectKey('[Dm7]a [G7]b [Cmaj7]c [Am7]d [Dm7]e [G7]f [C]g'), 'C');
    });

    test('with chords typed above the words', () {
      expect(
        detectKey('Em      C\nHello there\nG       D\nOld friend\nG\nEnd'),
        'G',
      );
    });

    test('minor keys, with their major 5th', () {
      expect(detectKey('[Am]a [F]b [C]c [G]d [Am]e [E7]f [Am]g'), 'Am');
    });

    test('blues and flat keys', () {
      expect(detectKey('[A7]a [D7]b [A7]c [E7]d [D7]e [A7]f'), 'A');
      expect(detectKey('[Bb]a [Eb]b [F]c [Gm]d [Bb]e'), 'Bb');
    });

    test('slash chords count by their root, half-diminished as dim', () {
      expect(detectKey('[C]a [G/B]b [Am]c [Bm7b5]d [E7]e [Am]f'), 'Am');
    });

    test('too few chords to tell: the first chord wins', () {
      expect(detectKey('Bm   G   D\nWords here'), 'Bm'); // or D
      expect(detectKey('[C]a [F]b'), 'C'); // or F
    });

    test('N.C. and other non-chords are skipped', () {
      expect(detectKey('[N.C.]a [D]b [G]c [A7]d [D]e'), 'D');
    });
  });

  test('parseChordPro splits chords, labels and empty lines', () {
    final lines = parseChordPro('{c: Chorus}\n[G]Amazing [C]grace\n\nplain');
    expect(lines[0].type, LineType.label);
    expect(lines[0].label, 'Chorus');
    expect(lines[1].segments.map((s) => s.chord), ['G', 'C']);
    expect(lines[1].segments.map((s) => s.text), ['Amazing ', 'grace']);
    expect(lines[2].type, LineType.empty);
    expect(lines[3].hasChords, isFalse);
  });

  group('chordsOverLyricsToChordPro', () {
    test('inserts chords at their columns', () {
      const notes = 'G       C\nAmazing grace';
      expect(chordsOverLyricsToChordPro(notes), '[G]Amazing [C]grace');
    });

    // A proportional font: "i" is half as wide as other letters and spaces.
    double narrowI(String s) =>
        s.split('').fold(0.0, (w, c) => w + (c == 'i' ? 0.5 : 1));

    test('with measure, chords go on the letter they were typed over', () {
      // Typed in that font, three spaces reach the "G" of "Go" (after four
      // narrow i's and a space); counting characters would put C in "iiii".
      const typed = '   C\niiii Go';
      expect(chordsOverLyricsToChordPro(typed), 'iii[C]i Go');
      expect(chordsOverLyricsToChordPro(typed, measure: narrowI), 'iiii [C]Go');
    });

    test('with measure, bars and repeat marks stay out of the words', () {
      expect(
        chordsOverLyricsToChordPro('G | x2\nGo on', measure: narrowI),
        '[G]Go on',
      );
    });

    test('chords after the words keep their distance', () {
      expect(
        chordsOverLyricsToChordPro('G         C\nAmazing'),
        '[G]Amazing   [C]',
      );
      expect(
        chordsOverLyricsToChordPro('G         C\nAmazing', measure: narrowI),
        '[G]Amazing    [C]', // its narrow "i" leaves one space more
      );
    });

    test('chord-only lines and other lines are unchanged by measure', () {
      const song = '| G | C | x2\n[Am]Inline\nPlain';
      expect(
        chordsOverLyricsToChordPro(song, measure: narrowI),
        chordsOverLyricsToChordPro(song),
      );
    });
  });

  group('chords on the line above the words', () {
    List<(int, String)> chordsOf(SongLine l) => [
      for (final m in l.marks)
        if (m.isChord) (m.column, m.text),
    ];

    test('are kept exactly as typed, over their words', () {
      final lines = parseChordPro(
        '{c: Verse}\n'
        'G       C/E       Am7\n'
        'Amazing grace how sweet',
      );
      expect(lines, hasLength(2));
      expect(lines[0].label, 'Verse');
      expect(lines[1].type, LineType.chordsOver);
      expect(lines[1].lyric, 'Amazing grace how sweet');
      // Each chord keeps the column it was typed at: over "A", "g" and "s".
      expect(chordsOf(lines[1]), [(0, 'G'), (8, 'C/E'), (18, 'Am7')]);
    });

    test('leading spaces in the words are kept', () {
      final line = parseChordPro('    D\n  Oh Lord').single;
      expect(line.lyric, '  Oh Lord');
      expect(chordsOf(line), [(4, 'D')]);
    });

    test('a chord-only line keeps bars and repeat marks', () {
      final line = parseChordPro('| G  D | Em  C | x2').single;
      expect(line.lyric, '');
      expect(chordsOf(line).map((c) => c.$2), ['G', 'D', 'Em', 'C']);
      expect(line.marks.map((m) => m.text), contains('x2'));
    });

    test('section labels and inline lines below are not merged', () {
      final lines = parseChordPro(
        'G  D\n{c: Chorus}\nC  G\n[Am]Already inline',
      );
      expect(lines[0].type, LineType.chordsOver);
      expect(lines[0].lyric, '');
      expect(lines[1].label, 'Chorus');
      expect(lines[2].lyric, '');
      expect(lines[3].type, LineType.lyric);
      expect(lines[3].segments.first.chord, 'Am');
    });

    test('ordinary lyrics are not mistaken for chords', () {
      for (final text in ['Amazing grace', 'A long way', 'Bad day', 'Go']) {
        expect(isChordLine(text), isFalse, reason: text);
      }
      expect(isChordLine('N.C.'), isFalse); // no actual chord
    });

    test('the key is guessed from them too', () {
      expect(detectKey('Bm   G   D\nWords here'), 'Bm');
    });

    test('search text leaves the chords out', () {
      final plain = plainLyrics('Am      F\nHello there\nG  C\n[Dm]Inline');
      expect(plain, 'Hello there\nInline');
    });

    test(
      'search text leaves out bar lines and repeats of chord-only lines',
      () {
        expect(
          plainLyrics('| G | C | x2\nG  C\nGo on\n[G] | [D] (x4)'),
          'Go on',
        );
      },
    );

    test('search text has no trailing spaces left by chords', () {
      expect(plainLyrics('G           C\nAmazing'), 'Amazing');
      expect(plainLyrics('[G]Amazing [C]'), 'Amazing');
    });
  });
}
