// A song as lines of words with chords attached to letters, for adding and
// changing chords by tapping. Lines that aren't changed keep their exact
// text; a changed line is written back with inline chords: "[G]Amazing".

import 'chord_columns.dart';
import 'chords.dart';
import 'song_text.dart';

/// One line of a song in the chord editor.
class SheetLine {
  /// The song's own text for this line (two lines for chords typed above
  /// the words), written back unchanged unless [edited].
  final List<String> source;

  /// The words, if chords can be added to this line (not for blank lines,
  /// section labels or lines of chords only).
  final String? words;

  /// Chord at each letter of [words], by position (a position past the last
  /// letter is a chord after the words).
  final Map<int, String> chords;

  /// For a line of chords only (no words), like the chords leading from a
  /// verse into the chorus: its chords and marks ("|", "x2") in order.
  final List<String>? row;

  final bool edited;

  const SheetLine._(
    this.source,
    this.words,
    this.chords,
    this.edited, {
    this.row,
  });

  bool get canHoldChords => words != null;

  bool get isChordRow => row != null;

  /// A blank line, a {directive} such as a section label, or a heading
  /// like "[Chorus]" or "Verse 2:" (see [sectionHeading]).
  bool get isBlankOrLabel => words == null && row == null;

  /// The line as song text.
  List<String> get text {
    if (!edited) return source;
    if (row case final row?) {
      // Spaced out like a chord line typed by hand; gone once empty.
      return row.isEmpty ? const [] : [row.join('   ')];
    }
    final w = words!;
    final positions = chords.keys.toList()..sort();
    final longest = positions.isEmpty ? 0 : positions.last;
    // Chords after the words sit over spaces.
    var out = w.padRight(longest);
    for (final at in positions.reversed) {
      out = '${out.substring(0, at)}[${chords[at]}]${out.substring(at)}';
    }
    return [out];
  }

  SheetLine _with(Map<int, String> chords) =>
      SheetLine._(source, words, Map.unmodifiable(chords), true);

  SheetLine _withRow(List<String> row) =>
      SheetLine._(source, null, const {}, true, row: List.unmodifiable(row));
}

class SongSheet {
  final List<SheetLine> lines;
  const SongSheet(this.lines);

  /// Reads [content]. [measure] sizes text in the font chords typed above
  /// the words are shown in, to find which letter each chord is over (as the
  /// song screen shows them).
  factory SongSheet.parse(String content, {required MeasureText measure}) {
    final raw = songLines(content);
    final lines = <SheetLine>[];
    for (var i = 0; i < raw.length; i++) {
      final line = raw[i];
      final trimmed = line.trim();
      if (isChordLine(line)) {
        final next = i + 1 < raw.length ? raw[i + 1] : null;
        if (next != null && isWordsUnderChords(next)) {
          final words = next.trimRight();
          lines.add(
            SheetLine._(
              [line, next],
              words,
              Map.unmodifiable(chordsOverWords(line, words, measure)),
              false,
            ),
          );
          i++;
        } else {
          // Chords only (an intro, or chords leading into the next part).
          lines.add(
            SheetLine._(
              [line],
              null,
              const {},
              false,
              row: List.unmodifiable([
                for (final m in chordMarksOf(line)) m.text,
              ]),
            ),
          );
        }
      } else if (trimmed.isEmpty ||
          (trimmed.startsWith('{') && trimmed.endsWith('}')) ||
          sectionHeading(line) != null) {
        lines.add(SheetLine._([line], null, const {}, false));
      } else {
        final (words, chords) = _inline(line);
        lines.add(SheetLine._([line], words, Map.unmodifiable(chords), false));
      }
    }
    return SongSheet(lines);
  }

  /// The song text, with only changed lines rewritten.
  String get text => [for (final l in lines) ...l.text].join('\n');

  bool get hasChords => lines.any((l) => l.chords.isNotEmpty);

  /// Puts [chord] at letter [at] of line [line], replacing any chord there;
  /// null removes it.
  SongSheet withChord(int line, int at, String? chord) {
    final l = lines[line];
    assert(l.canHoldChords);
    final chords = Map.of(l.chords);
    if (chord == null || chord.trim().isEmpty) {
      if (chords.remove(at) == null) return this;
    } else {
      if (chords[at] == chord) return this;
      chords[at] = chord.trim();
    }
    return _replace(line, l._with(chords));
  }

  /// Moves the chord at letter [from] of line [line] to letter [to]
  /// (replacing a chord already there).
  SongSheet moveChord(int line, int from, int to) {
    final l = lines[line];
    final chord = l.chords[from];
    if (chord == null || from == to || to < 0) return this;
    final chords = Map.of(l.chords)
      ..remove(from)
      ..[to] = chord;
    return _replace(line, l._with(chords));
  }

  /// On the line of chords only [line]: puts [chord] in place of item
  /// [index] (or after the last, when [index] is the number of items);
  /// null removes it. A line left without chords goes.
  SongSheet withRowChord(int line, int index, String? chord) {
    final l = lines[line];
    final row = [...l.row!];
    if (chord == null || chord.trim().isEmpty) {
      if (index >= row.length) return this;
      row.removeAt(index);
    } else if (index >= row.length) {
      row.add(chord.trim());
    } else {
      if (row[index] == chord.trim()) return this;
      row[index] = chord.trim();
    }
    if (!row.any(isChordToken)) {
      return SongSheet([...lines]..removeAt(line));
    }
    return _replace(line, l._withRow(row));
  }

  /// Adds a new line holding just [chord] before line [before] (or at the
  /// end, when [before] is the number of lines).
  SongSheet insertRow(int before, String chord) => SongSheet(
    [...lines]..insert(
      before,
      SheetLine._(
        const [],
        null,
        const {},
        true,
        row: List.unmodifiable([chord.trim()]),
      ),
    ),
  );

  SongSheet _replace(int index, SheetLine line) =>
      SongSheet([...lines]..[index] = line);

  /// The chords used in the song, most used first (ties: first used first).
  List<String> get chordsUsed {
    final count = <String, int>{};
    for (final l in lines) {
      final all = l.canHoldChords
          ? [for (final at in l.chords.keys.toList()..sort()) l.chords[at]!]
          : l.row ?? const <String>[];
      for (final c in all) {
        if (isChordToken(c)) count[c] = (count[c] ?? 0) + 1;
      }
    }
    final order = count.keys.toList();
    return order..sort((a, b) {
      final byUse = count[b]!.compareTo(count[a]!);
      return byUse != 0 ? byUse : order.indexOf(a).compareTo(order.indexOf(b));
    });
  }
}

/// "[G]Amazing [C]grace" -> ("Amazing grace", {0: G, 8: C}).
(String, Map<int, String>) _inline(String line) {
  final chords = <int, String>{};
  final words = StringBuffer();
  var last = 0;
  for (final m in RegExp(r'\[([^\]]*)\]').allMatches(line)) {
    words.write(line.substring(last, m.start));
    final chord = m.group(1)!.trim();
    if (chord.isNotEmpty) chords[words.length] = chord;
    last = m.end;
  }
  words.write(line.substring(last));
  final text = words.toString().trimRight();
  return (text, chords);
}
