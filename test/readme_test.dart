import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the README says these do.
void main() {
  test('chord examples in the README', () {
    expect(transposeChord('Bb/D', 2), 'C/E');
    expect(transposeChord('G#', 2, spelling: Spelling.flats), 'Bb');
    expect(transposeKey('F', 2), 'G');
    expect(spellingForKey('F'), Spelling.flats);
    expect(detectKey('[G]Amazing [C]grace'), 'G');
    expect(chordsInKey('G').take(7), [
      'G',
      'Am',
      'Bm',
      'C',
      'D',
      'Em',
      'F#dim',
    ]);
    expect(plainLyrics('[G]Amazing [C]grace'), 'Amazing grace');
    expect(
      chordsOverLyricsToChordPro('G       C\nAmazing grace'),
      contains('[G]'),
    );
  });
}
