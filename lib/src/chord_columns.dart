// Which letter of the words each chord typed above them is over. Internal:
// used by the song model (SongSheet) and by chordsOverLyricsToChordPro.

import 'chords.dart';

/// Which letter of [words] each chord on [chordLine] is over, by position,
/// measured with [measure] (people line chords up in a proportional font).
/// Chords after the words keep their distance, counted in spaces.
///
/// With every letter the same width (`measure` returning the length), each
/// chord lands at the column it was typed at.
///
/// [chordsOnly]: leave out marks such as bar lines and "x2".
Map<int, String> chordsOverWords(
  String chordLine,
  String words,
  MeasureText measure, {
  bool chordsOnly = false,
}) {
  final chords = <int, String>{};
  final wordsEnd = measure(words);
  final space = measure(' ');
  // Left edge of each letter of the words.
  final edges = [
    for (var i = 0; i <= words.length; i++) measure(words.substring(0, i)),
  ];
  for (final m in chordMarksOf(chordLine)) {
    if (chordsOnly && !m.isChord) continue;
    final x = measure(chordLine.substring(0, m.column));
    int at;
    if (x >= wordsEnd) {
      at = words.length + (space > 0 ? ((x - wordsEnd) / space).round() : 0);
    } else {
      at = 0;
      for (var i = 1; i < words.length; i++) {
        if ((edges[i] - x).abs() < (edges[at] - x).abs()) at = i;
      }
    }
    while (chords.containsKey(at)) {
      at++; // never two chords on one letter
    }
    chords[at] = m.text;
  }
  return chords;
}
