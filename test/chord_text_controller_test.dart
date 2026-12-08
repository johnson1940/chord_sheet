import 'package:flutter_test/flutter_test.dart';

import 'package:chord_sheet/chord_sheet.dart';

void main() {
  test('song text is split by how the song screen shows it', () {
    const text =
        '{c: Verse}\n'
        'G        C\n'
        'Amazing grace\n'
        '[D]How [Em7]sweet';
    final runs = [
      for (final r in sheetRuns(text)) (text.substring(r.start, r.end), r.kind),
    ];
    expect(runs, [
      ('{c: Verse}', SheetRunKind.label),
      ('\n', SheetRunKind.words),
      ('G        C', SheetRunKind.chordLine),
      ('\n', SheetRunKind.words),
      ('Amazing grace', SheetRunKind.words),
      ('\n', SheetRunKind.words),
      ('[', SheetRunKind.bracket),
      ('D', SheetRunKind.chord),
      (']', SheetRunKind.bracket),
      ('How ', SheetRunKind.words),
      ('[', SheetRunKind.bracket),
      ('Em7', SheetRunKind.chord),
      (']', SheetRunKind.bracket),
      ('sweet', SheetRunKind.words),
    ]);
    // Nothing left out or added.
    expect(
      sheetRuns(text).map((r) => text.substring(r.start, r.end)).join(),
      text,
    );
    expect(sheetRuns(''), isEmpty);
    expect(sheetRuns('\n\n').map((r) => r.kind), [
      SheetRunKind.words,
      SheetRunKind.words,
    ]);
  });
}
