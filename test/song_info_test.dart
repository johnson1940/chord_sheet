import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the directives a song has', () {
    final info = SongInfo.of(
      '{title: Amazing Grace}\n'
      '{st: John Newton}\n'
      '{key: G}\n'
      '{capo: 2}\n'
      '{tempo: 90}\n'
      '{time: 3 / 4}\n'
      '{album: Hymns}\n'
      '[G]Amazing [C]grace',
    );
    expect(info.title, 'Amazing Grace');
    expect(info.artist, 'John Newton');
    expect(info.key, 'G');
    expect(info.capo, 2);
    expect(info.tempo, 90);
    expect(info.time, '3/4');
    expect(info.all['album'], 'Hymns');
  });

  test('a song without directives has none', () {
    final info = SongInfo.of('G     C\nAmazing grace\n{c: Chorus}');
    expect(info.title, isNull);
    expect(info.key, isNull);
    expect(info.capo, isNull);
    expect(info.all, {'c': 'Chorus'});
  });

  test('a directive inside a line is not one', () {
    expect(SongInfo.of('Sing {key: G} loud').key, isNull);
  });
}
