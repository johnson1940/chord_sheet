import 'dart:math';

import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _pieces = [
  'G        C',
  'Am   F   C   G',
  '| G | C | x2',
  '|: D  A :| (2x)',
  'N.C.     E7',
  'Amazing grace, how sweet',
  'Go on',
  '',
  '   ',
  '\t',
  'G\t\tC',
  'A',
  'Am',
  '[G]Inline [C]chords',
  '[G',
  'G]',
  '[',
  ']',
  '[]',
  '[ ]',
  '[[G]]',
  '[G][C][D]',
  '{title: X}',
  '{',
  '{c:',
  '{c: Chorus}',
  '{soc}',
  '{eoc}',
  '{key: }',
  '{key: Zm}',
  '[Chorus]',
  'Verse 2:',
  'CHORUS',
  '(Bridge)',
  'Repeat chorus',
  'मेरे दिल में',
  'என் இதயம்',
  'يا قلبي',
  '사랑해요',
  '👨‍👩‍👧 emoji',
  'Ünïcödé',
  'averyveryveryveryveryveryveryveryverylongwordwithoutanyspacesatall',
  'G' * 3,
  'Gsus4/F#  Am(maj7)  C°  (G)  G6/9',
  'x2',
  '%',
  '/',
  '-',
  'G                                                                  C',
  '​',
  'C​',
  '﻿',
  'a b',
  'Bb Eb F Gm',
  'H',
  'G*',
];
const _breaks = ['\n', '\r\n', '\r', ' ', '\n\n'];

String randomSong(Random r) {
  final n = r.nextInt(14);
  final b = StringBuffer();
  for (var i = 0; i < n; i++) {
    b.write(_pieces[r.nextInt(_pieces.length)]);
    if (i < n - 1) b.write(_breaks[r.nextInt(_breaks.length)]);
  }
  return b.toString();
}

double prop(String s) => s.runes.fold(
  0.0,
  (w, c) =>
      w +
      (c == 0x69
          ? 0.4
          : c > 0x2000
          ? 1.6
          : 1),
);

void main() {
  test('functions never throw, and keep their promises', () {
    final r = Random(42);
    for (var i = 0; i < 3000; i++) {
      final song = randomSong(r);
      try {
        final lines = parseChordPro(song);
        plainLyrics(song);
        detectKey(song);
        SongInfo.of(song);
        chordsOverLyricsToChordPro(song);
        chordsOverLyricsToChordPro(song, measure: prop);
        lyricsOnly(lines);
        for (final l in lines) {
          for (final s in l.segments) {
            transposeChord(s.chord, r.nextInt(23) - 11);
          }
          for (final m in l.marks) {
            transposeChord(m.text, 5, spelling: Spelling.flats);
          }
        }
        final runs = sheetRuns(song);
        if (song.isNotEmpty) {
          expect(runs.first.start, 0);
          expect(runs.last.end, song.length);
          for (var k = 1; k < runs.length; k++) {
            expect(runs[k].start, runs[k - 1].end);
          }
        }
        var sheet = SongSheet.parse(song, measure: prop);
        sheet.chordsUsed;
        for (var e = 0; e < 4 && sheet.lines.isNotEmpty; e++) {
          final li = r.nextInt(sheet.lines.length);
          final l = sheet.lines[li];
          if (l.canHoldChords) {
            final at = r.nextInt(l.words!.length + 3);
            sheet = switch (r.nextInt(3)) {
              0 => sheet.withChord(li, at, 'D/F#'),
              1 => sheet.withChord(li, at, null),
              _ => sheet.moveChord(li, at, at + 1),
            };
          } else if (l.isChordRow) {
            sheet = sheet.withRowChord(li, r.nextInt(l.row!.length + 1), 'Em');
          } else {
            sheet = sheet.insertRow(li, 'C');
          }
        }
        // What it writes back reads again.
        SongSheet.parse(sheet.text, measure: prop);
        parseChordPro(sheet.text);
      } catch (e, st) {
        fail(
          'song #$i ${song.codeUnits.length} chars: ${Uri.encodeComponent(song)}\n$e\n$st',
        );
      }
    }
  });

  testWidgets('views lay out without errors, narrow and big', (tester) async {
    final r = Random(7);
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    for (var i = 0; i < 120; i++) {
      final song = randomSong(r);
      final size = [12.0, 18.0, 40.0][i % 3];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  ChordSheetView(
                    song: song,
                    fontSize: size,
                    transpose: i % 5 - 2,
                    showChords: i % 4 != 0,
                    highlight: (line: i % 6, chord: i % 3),
                  ),
                  ChordSheetEditor(
                    controller: TextEditingController(text: song),
                    fontSize: size,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final error = tester.takeException();
      if (error != null) {
        fail('song #$i size $size: ${Uri.encodeComponent(song)}\n$error');
      }
    }
  });
}
