// Reading song text, and transposing. Two ways of writing chords are
// understood, and can be mixed in one song:
//   inline (ChordPro):   [G]Amazing [C]grace, how [G]sweet
//   chords above words:  G       C
//                        Amazing grace, how sweet

import 'chord_columns.dart';
import 'song_text.dart';

/// Width of [text] in the font the song is shown in (for example with a
/// [TextPainter]). Used to find which letter a chord typed above the words
/// is over, as people line chords up in a proportional font.
typedef MeasureText = double Function(String text);

/// A piece of a line with inline chords: a [chord] and the words after it,
/// up to the next chord. "[G]Amazing [C]grace" is ("G", "Amazing ") and
/// ("C", "grace").
class ChordSegment {
  /// The chord over the start of [text]; '' for words before the first
  /// chord.
  final String chord;

  /// The words, with their spaces.
  final String text;

  const ChordSegment(this.chord, this.text);
}

/// Something written on a chord line, at the column it was typed: a chord, or
/// a mark such as a bar line or "x2".
class ChordMark {
  /// Where it starts on the line, counted in characters as typed.
  final int column;

  /// What was typed: "G", "Am7", "|" or "x2".
  final String text;

  /// Whether [text] is a chord (see [isChordToken]), not a mark.
  final bool isChord;

  const ChordMark(this.column, this.text, {required this.isChord});
}

enum LineType {
  /// Words with inline [chords], as [segments].
  lyric,

  /// A chord line typed above the words: [marks] over [lyric] ('' when the
  /// chords have no words under them). Shown exactly as typed.
  chordsOver,

  /// A section label: {c: Chorus}, {soc}, or a heading like "[Chorus]" or
  /// "Verse 2:" (see [sectionHeading]). Its name is [label].
  label,

  /// A blank line.
  empty,
}

/// One line of a song as [parseChordPro] reads it. Which fields hold
/// something depends on its [type].
class SongLine {
  final LineType type;

  /// For [LineType.lyric]: the words and their inline chords.
  final List<ChordSegment> segments;

  /// For [LineType.chordsOver]: the chords and marks, where they were typed.
  final List<ChordMark> marks;

  /// For [LineType.chordsOver]: the words under the chords, '' if none.
  final String lyric;

  /// For [LineType.label]: the section's name.
  final String label;

  const SongLine.lyric(this.segments)
    : type = LineType.lyric,
      marks = const [],
      lyric = '',
      label = '';
  const SongLine.chordsOver(this.marks, this.lyric)
    : type = LineType.chordsOver,
      segments = const [],
      label = '';
  const SongLine.label(this.label)
    : type = LineType.label,
      segments = const [],
      marks = const [],
      lyric = '';
  const SongLine.empty()
    : type = LineType.empty,
      segments = const [],
      marks = const [],
      lyric = '',
      label = '';

  /// Whether the line has any chord (not only marks like "|" or "x2").
  bool get hasChords =>
      segments.any((s) => s.chord.isNotEmpty) || marks.any((m) => m.isChord);
}

final _chordMarker = RegExp(r'\[([^\]]*)\]');

/// Turns song text into lines of (chord, text) segments ready to render.
/// Chords may be inline or on the line above the words (see top of file).
/// Supports {c: Chorus} / {comment: ...} / {soc} as section labels;
/// other {directives} are ignored.
List<SongLine> parseChordPro(String content) {
  final result = <SongLine>[];
  final lines = songLines(content);
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trimRight();
    final trimmed = line.trim();

    if (isChordLine(line)) {
      final next = i + 1 < lines.length ? lines[i + 1].trimRight() : null;
      if (next != null && _isWordsUnderChords(next)) {
        result.add(SongLine.chordsOver(_chordMarks(line), next));
        i++; // the words below are used up
      } else {
        result.add(SongLine.chordsOver(_chordMarks(line), ''));
      }
      continue;
    }

    if (trimmed.isEmpty) {
      result.add(const SongLine.empty());
      continue;
    }

    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      final inner = trimmed.substring(1, trimmed.length - 1);
      final colon = inner.indexOf(':');
      final name = (colon == -1 ? inner : inner.substring(0, colon))
          .trim()
          .toLowerCase();
      final value = colon == -1 ? '' : inner.substring(colon + 1).trim();
      switch (name) {
        case 'c' || 'comment' || 'ci' || 'comment_italic':
          if (value.isNotEmpty) result.add(SongLine.label(value));
        case 'soc' || 'start_of_chorus' || 'chorus':
          result.add(SongLine.label(value.isEmpty ? 'Chorus' : value));
        case 'sov' || 'start_of_verse':
          result.add(SongLine.label(value.isEmpty ? 'Verse' : value));
        case 'sob' || 'start_of_bridge':
          result.add(SongLine.label(value.isEmpty ? 'Bridge' : value));
        // Any other section ChordPro allows: {start_of_intro},
        // {start_of_stanza: Stanza 2}, {start_of_tab}.
        case final n when n.startsWith('start_of_') && n.length > 9:
          final part = n.substring(9).replaceAll('_', ' ');
          result.add(
            SongLine.label(
              value.isNotEmpty
                  ? value
                  : part[0].toUpperCase() + part.substring(1),
            ),
          );
        default:
          break; // {title:}, {eoc}, etc.
      }
      continue;
    }

    if (sectionHeading(line) case final heading?) {
      result.add(SongLine.label(heading));
      continue;
    }

    final segments = <ChordSegment>[];
    var last = 0;
    var pendingChord = '';
    for (final m in _chordMarker.allMatches(line)) {
      final text = line.substring(last, m.start);
      if (text.isNotEmpty || pendingChord.isNotEmpty) {
        segments.add(ChordSegment(pendingChord, text));
      }
      pendingChord = m.group(1)!.trim();
      last = m.end;
    }
    segments.add(ChordSegment(pendingChord, line.substring(last)));
    result.add(SongLine.lyric(segments));
  }
  return result;
}

// ---------------------------------------------------------------- transpose

const _sharps = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];
const _flats = [
  'C',
  'Db',
  'D',
  'Eb',
  'E',
  'F',
  'Gb',
  'G',
  'Ab',
  'A',
  'Bb',
  'B',
];
final _rootOrBass = RegExp(r'(^\(?|/)([A-G][#b]?)');

/// How to write black-key notes: as flats (Bb), as sharps (A#), or [either],
/// which keeps whatever the original chord used.
enum Spelling { flats, sharps, either }

int _semitone(String note) {
  final i = _sharps.indexOf(note);
  return i != -1 ? i : _flats.indexOf(note);
}

int _wrap(int n) => (n % 12 + 12) % 12;

/// Transposes a chord by [steps] semitones. Handles slash chords (G/B -> A/C#).
/// [spelling] picks sharps or flats (see [spellingForKey]); by default flats
/// stay flats. Anything unrecognised (e.g. "N.C.") is unchanged, and so are
/// words that start like a note, such as a section name in brackets
/// ("Chorus", not "Dhorus").
String transposeChord(
  String chord,
  int steps, {
  Spelling spelling = Spelling.either,
}) {
  if (steps % 12 == 0 || _isWord(chord)) return chord;
  return chord.replaceAllMapped(_rootOrBass, (m) {
    final note = m.group(2)!;
    final index = _semitone(note);
    if (index == -1) return m.group(0)!;
    final n = _wrap(index + steps);
    final useFlats = switch (spelling) {
      Spelling.flats => true,
      Spelling.sharps => false,
      Spelling.either => note.endsWith('b'),
    };
    return m.group(1)! + (useFlats ? _flats[n] : _sharps[n]);
  });
}

// ------------------------------------------------------------------ keys

final _keyPattern = RegExp(r'^\s*([A-G][#b]?)\s*(m(?!aj)|min|minor)?');

/// The usual name of each major / minor key, by semitone from C.
const _majorKeys = [
  'C',
  'Db',
  'D',
  'Eb',
  'E',
  'F',
  'F#',
  'G',
  'Ab',
  'A',
  'Bb',
  'B',
];
const _minorKeys = [
  'C',
  'C#',
  'D',
  'Eb',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'Bb',
  'B',
];

/// Keys whose scale is written with flats; C major and A minor have no
/// accidentals, every other key uses sharps.
const _flatMajors = {1, 3, 5, 8, 10}; // Db Eb F Ab Bb
const _flatMinors = {0, 2, 3, 5, 7, 10}; // Cm Dm Ebm Fm Gm Bbm

({int root, bool minor})? _parseKey(String key) {
  final m = _keyPattern.firstMatch(key);
  if (m == null) return null;
  final root = _semitone(m.group(1)!);
  return root == -1 ? null : (root: root, minor: m.group(2) != null);
}

/// Moves a key by [steps] and names it the way musicians usually write it:
/// D +1 -> Eb (not D#), A minor +1 -> Bbm, F +2 -> G.
String transposeKey(String key, int steps) {
  if (steps % 12 == 0) return key;
  final k = _parseKey(key);
  if (k == null) return transposeChord(key, steps);
  final n = _wrap(k.root + steps);
  return k.minor ? '${_minorKeys[n]}m' : _majorKeys[n];
}

/// Whether chords in [key] are written with sharps or flats, e.g. F and Bb
/// use flats, G and E use sharps. C / Am (or an unknown key) => [Spelling.either].
Spelling spellingForKey(String key) {
  final k = _parseKey(key);
  if (k == null || (!k.minor && k.root == 0) || (k.minor && k.root == 9)) {
    return Spelling.either;
  }
  final flats = k.minor ? _flatMinors : _flatMajors;
  return flats.contains(k.root) ? Spelling.flats : Spelling.sharps;
}

/// The chords of a major and of a minor key, as (semitones above the home
/// note, kind): '' major, 'm' minor, 'dim' diminished. Minor keys also have
/// the major 5th (E in Am), as most songs in minor use it.
const _majorDegrees = [
  (0, ''),
  (2, 'm'),
  (4, 'm'),
  (5, ''),
  (7, ''),
  (9, 'm'),
  (11, 'dim'),
];
const _minorDegrees = [
  (0, 'm'),
  (2, 'dim'),
  (3, ''),
  (5, 'm'),
  (7, 'm'),
  (7, ''),
  (8, ''),
  (10, ''),
];

/// A chord as (root semitone, kind) for matching it against keys: Am7 is
/// (9, 'm'), G7 and Gsus4 are (7, ''), Bm7b5 is (11, 'dim'). The bass note
/// of a slash chord doesn't count. Null if it doesn't start with a note.
(int, String)? _chordKind(String chord) {
  final parts = splitChord(
    chord.replaceAll(RegExp(r'[()]'), '').split('/').first.trim(),
  );
  if (parts == null) return null;
  final root = _semitone(parts.root);
  if (root == -1) return null;
  final s = parts.suffix;
  final kind =
      s.startsWith('dim') ||
          s.startsWith('m7b5') ||
          s.startsWith('ø') ||
          s.startsWith('°')
      ? 'dim'
      : RegExp(r'^(m(?!aj)|min)').hasMatch(s)
      ? 'm'
      : '';
  return (root, kind);
}

/// Best guess at a song's key when none was entered. Every major and minor
/// key is scored against all the song's chords: chords that belong to the
/// key count for it and others against it, and starting, ending and often
/// coming back on the key's home chord count extra. So a song in G that
/// opens on Em, or a ii-V-I in C (Dm7 G7 C), still comes out right. Ties
/// go to the key of the first chord. Returns '' if the song has no chords.
///
/// Still a guess: songs full of chords from outside their key can fool it.
/// A `{key:}` the song gives should win over it (as [SongInfo.key] does in
/// the song views).
String detectKey(String content) {
  final chords = [
    for (final m in _chordMarker.allMatches(
      chordsOverLyricsToChordPro(content),
    ))
      if (!_isWord(m.group(1)!)) ?_chordKind(m.group(1)!),
  ];
  if (chords.isEmpty) return '';

  final scored = <({int root, bool minor, double score})>[];
  for (final minor in [false, true]) {
    for (var root = 0; root < 12; root++) {
      final degrees = minor ? _minorDegrees : _majorDegrees;
      final inKey = {
        for (final (step, kind) in degrees) (_wrap(root + step), kind),
      };
      final home = (root, minor ? 'm' : '');
      var score = 0.0;
      for (final c in chords) {
        score += inKey.contains(c) ? 1 : -1; // fits the key, or not
        if (c == home) score += 0.5; // the home chord, heard often
      }
      if (chords.first == home) score += 1.5; // songs often start home
      if (chords.last == home) score += 1.5; // and usually end there
      scored.add((root: root, minor: minor, score: score));
    }
  }
  final top = scored.map((k) => k.score).reduce((a, b) => a > b ? a : b);
  final best = scored.where((k) => k.score == top).toList();
  bool homeIs((int, String) c, ({int root, bool minor, double score}) k) =>
      c == (k.root, k.minor ? 'm' : '');
  final key =
      best.where((k) => homeIs(chords.first, k)).firstOrNull ??
      best.where((k) => homeIs(chords.last, k)).firstOrNull ??
      best.first;
  return key.minor ? '${_minorKeys[key.root]}m' : _majorKeys[key.root];
}

// ---------------------------------------------------------- chord names

/// The kinds of chord offered when adding chords, as written after the root:
/// "" is major (G), "m" minor (Gm), and so on.
const chordTypes = [
  (suffix: '', name: 'Major'),
  (suffix: 'm', name: 'Minor'),
  (suffix: '7', name: '7th'),
  (suffix: 'maj7', name: 'Maj 7th'),
  (suffix: 'm7', name: 'Minor 7th'),
  (suffix: '9', name: '9th'),
  (suffix: 'sus2', name: 'Sus 2'),
  (suffix: 'sus4', name: 'Sus 4'),
  (suffix: 'aug', name: 'Aug'),
  (suffix: 'dim', name: 'Dim'),
];

/// The 12 notes from C, named for [spelling]: Db or C# and so on. With
/// [Spelling.either], the names most chord sheets use (C# F# but Eb Ab Bb).
List<String> noteNames(Spelling spelling) => switch (spelling) {
  Spelling.sharps => _sharps,
  Spelling.flats => _flats,
  Spelling.either => _minorKeys,
};

/// The chords that belong to [key], home chord first: in G, G Am Bm C D Em
/// F#dim; in Am, Am Bdim C Dm Em F G (plus E, the usual 5th in minor).
/// Empty if [key] isn't a key.
List<String> chordsInKey(String key) {
  final k = _parseKey(key);
  if (k == null) return const [];
  final spelling = spellingForKey(key);
  final names = noteNames(
    spelling == Spelling.either ? Spelling.sharps : spelling,
  );
  return [
    for (final (step, kind) in k.minor ? _minorDegrees : _majorDegrees)
      names[_wrap(k.root + step)] + kind,
  ];
}

/// Splits a chord into its root and the rest: "F#m7" -> ("F#", "m7").
/// Null if it doesn't start with a note.
({String root, String suffix})? splitChord(String chord) {
  final m = RegExp(r'^([A-G][#b]?)(.*)$').firstMatch(chord);
  return m == null ? null : (root: m.group(1)!, suffix: m.group(2)!);
}

// ------------------------------------------------- chords above the words

/// A chord name: root; kind (m, maj, dim, aug, sus, add, °, ø, +); number;
/// more extensions (sus4, add9, b5, #11); 6/9; an extension in brackets
/// (Am(maj7), A7(b9)); a bass note (D/F#).
const _chord =
    r'[A-G][#b]?(?:maj|min|dim|aug|sus|add|m|M|°|ø|\+)?\d*(?:/9)?'
    r'(?:(?:sus|add|maj|b|#)\d+)*(?:\((?:maj|add|sus|no|b|#)?\d+\))?'
    r'(?:/[A-G][#b]?)?';

/// A chord, or one in brackets as chord sheets mark optional chords: (G).
final _chordToken = RegExp('^(?:$_chord|\\($_chord\\))\$');

/// Marks often found on chord lines that are not chords: bar lines and
/// repeat bars (| || |: :|), dashes, "%" (repeat the bar), "N.C." (no
/// chord) and repeat counts like x2, 2x, (x4) or (2x).
final _chordLineMark = RegExp(
  r'^(?::?\|+:?|-+|/|%|N\.?C\.?|\(?(?:[x×]\d+|\d+[x×])\)?)$',
  caseSensitive: false,
);

/// True for a chord name such as G, Am7, F#m, Bbmaj7, Csus4, D/F#, C°,
/// G6/9, Am(maj7) or (G).
bool isChordToken(String token) => _chordToken.hasMatch(token);

/// True for marks found on chord lines that are not chords: bar lines,
/// dashes, "N.C." and repeat counts like x2.
bool isChordLineMark(String token) => _chordLineMark.hasMatch(token);

/// True for a line holding only chords (plus bar lines and repeat marks),
/// like "G   C/E   Am7 | x2". Zero-width characters, which text copied from
/// websites can carry, are ignored.
bool isChordLine(String line) {
  final tokens = [
    for (final t in line.trim().split(RegExp(r'\s+')))
      if (withoutInvisibles(t) case final clean when clean.isNotEmpty) clean,
  ];
  if (tokens.isEmpty) return false;
  return tokens.any(_chordToken.hasMatch) &&
      tokens.every(
        (t) => _chordToken.hasMatch(t) || _chordLineMark.hasMatch(t),
      );
}

/// Whether [line], right under a chord line, holds the words those chords go
/// with (rather than a {section label}, another chord line, a blank line or
/// a line already using inline chords).
bool isWordsUnderChords(String line) => _isWordsUnderChords(line);

bool _isWordsUnderChords(String line) =>
    line.trim().isNotEmpty &&
    !isChordLine(line) &&
    !line.trim().startsWith('{') &&
    !_chordMarker.hasMatch(line) &&
    sectionHeading(line) == null;

// ------------------------------------------------------------ headings

/// Section names as songs from chord sites, songbooks and other languages
/// write them: English; Spanish, Portuguese, French, German; and the parts
/// of Indian songs (pallavi, charanam, mukhda, antara, sthayi).
const _sectionNames =
    r'intro|verse|pre-?chorus|chorus|post-?chorus|refrain|bridge|outro|'
    r'ending|interlude|instrumental|solo|tag|coda|hook|breakdown|vamp|'
    r'turnaround|riff|'
    r'coro|estribillo|estrofa|puente|verso|ponte|refrão|strophe|couplet|'
    r'stanza|'
    r'pallavi|anupallavi|charanam|mukhda|mukhra|antara|sthayi|sanchari';

/// "Chorus", "Verse 2:", "BRIDGE x2", "Chorus (repeat)", "Repeat chorus",
/// or a section name with a note before a colon: "Verse 1 (soft):".
final _plainHeading = RegExp(
  '^(?:repeat\\s+)?(?:$_sectionNames)(?:\\s*\\d+)?'
  '(?:\\s*\\(?(?:x\\d+|\\d+x|repeat)\\)?)?\\s*[:.]?\$'
  '|^(?:$_sectionNames)[^:]{0,24}:\$',
  caseSensitive: false,
);

/// The section a heading line names, or null if [line] isn't a heading.
/// Headings are how songs pasted from chord sites mark their parts, on a
/// line of their own: "[Chorus]", "[Verse 1]" (anything in brackets that
/// isn't a chord), or a section name like "Verse 2:", "CHORUS", "Bridge x2"
/// or "(Chorus)". Song views show them like `{c: Chorus}`.
String? sectionHeading(String line) {
  var t = line.trim();
  if (t.isEmpty) return null;
  // [Chorus], [Verse 1], [Chorus x2]: brackets around something not a chord.
  final bracketed = RegExp(r'^\[([^\[\]]+)\]$').firstMatch(t);
  if (bracketed != null) {
    final inside = bracketed.group(1)!.trim();
    final notChord =
        !isChordToken(inside) &&
        !isChordLineMark(inside) &&
        (_isWord(inside) || !RegExp(r'^\(?[A-G]').hasMatch(inside));
    return notChord && inside.isNotEmpty ? inside : null;
  }
  // (Chorus), *Chorus*, -- Chorus --
  final wrapped = RegExp(r'^(?:\((.+)\)|\*+(.+?)\*+|-+\s*(.+?)\s*-+)$')
      .firstMatch(t);
  if (wrapped != null) {
    t = (wrapped.group(1) ?? wrapped.group(2) ?? wrapped.group(3)!).trim();
  }
  if (!_plainHeading.hasMatch(t)) return null;
  return t.replaceFirst(RegExp(r'\s*[:.]$'), '');
}

/// Whether [text], though it may start like a note, is a word rather than
/// a chord: "Chorus", "Bridge", "Go", "Ending". Chord kinds written after
/// the root (m, maj, min, dim, aug, sus, add, alt) don't make a word.
bool _isWord(String text) {
  final m = RegExp(r'^\(?[A-G][#b]?([A-Za-z]*)').firstMatch(text);
  if (m == null) return RegExp(r'^[A-Za-z]{2,}').hasMatch(text);
  final letters = m.group(1)!;
  return letters.isNotEmpty &&
      !RegExp(r'^(?:m|M|mi|ma|maj|min|dim|aug|sus|add|alt|dom|mmaj|minmaj)$')
          .hasMatch(letters);
}

/// Each chord and mark on a chord line, with the column it starts at.
List<ChordMark> chordMarksOf(String line) => _chordMarks(line);

List<ChordMark> _chordMarks(String line) => [
  for (final m in RegExp(r'\S+').allMatches(line))
    if (withoutInvisibles(m.group(0)!) case final text when text.isNotEmpty)
      ChordMark(m.start, text, isChord: _chordToken.hasMatch(text)),
];

/// Rewrites chords written on the line above the words as inline chords
/// (used to find the key and the words to search; songs are shown as typed):
///     G        C        G
///     Amazing grace how sweet the sound
/// becomes "[G]Amazing [C]grace how [G]sweet the sound". A chord line with
/// no words under it (intro, instrumental) keeps its own layout. Other
/// lines, including ones already using [inline] chords, are left alone.
///
/// Without [measure], each chord goes at its column, which is right for a
/// song typed in a monospaced font (such as a website's `<pre>` text). Songs
/// typed in a notes app were lined up in the phone's proportional font: give
/// [measure], the width of text in that font, and each chord goes on the
/// letter it was typed over, as [ChordSheetView] shows it. For example, with
/// a [TextPainter]:
///
/// ```dart
/// double measure(String s) => (TextPainter(
///       text: TextSpan(text: s, style: const TextStyle(fontSize: 18)),
///       textDirection: TextDirection.ltr,
///     )..layout()).width;
/// chordsOverLyricsToChordPro(song, measure: measure);
/// ```
String chordsOverLyricsToChordPro(String text, {MeasureText? measure}) {
  final width = measure ?? (String s) => s.length.toDouble();
  final lines = songLines(text);
  final out = <String>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (!isChordLine(line)) {
      out.add(line);
      continue;
    }
    final next = i + 1 < lines.length ? lines[i + 1] : null;
    if (next != null && _isWordsUnderChords(next)) {
      final words = next.trimRight();
      final chords = chordsOverWords(line, words, width, chordsOnly: true);
      final positions = chords.keys.toList()..sort();
      // Chords after the words sit over spaces.
      var lyric = words.padRight(positions.isEmpty ? 0 : positions.last);
      for (final at in positions.reversed) {
        lyric =
            '${lyric.substring(0, at)}[${chords[at]}]${lyric.substring(at)}';
      }
      out.add(lyric.trimRight());
      i++; // the words below are used up
    } else {
      // Chords only: bracket them where they are, keeping bars and repeats.
      out.add(
        line.trimRight().replaceAllMapped(
          RegExp(r'\S+'),
          (m) => switch (withoutInvisibles(m.group(0)!)) {
            final t when _chordToken.hasMatch(t) => '[$t]',
            final t => t,
          },
        ),
      );
    }
  }
  return out.join('\n');
}

/// The words of a song without any chords, for searching: "amazing" matches
/// "Amaz[G]ing", and "am" does not match every song with an Am chord.
/// Lines of only chords are left out with their bar lines and repeat marks
/// ("| G | C | x2").
String plainLyrics(String content) => [
  for (final line in chordsOverLyricsToChordPro(content).split('\n'))
    ?_wordsOf(line),
].join('\n');

/// The words of one line of [plainLyrics], or null if it has none.
String? _wordsOf(String line) {
  final words = line.replaceAll(_chordMarker, '').trimRight();
  final tokens = words.trim().split(RegExp(r'\s+'));
  if (tokens.first.isEmpty || tokens.every(_chordLineMark.hasMatch)) {
    return null; // blank, or only bar lines and repeat marks were left
  }
  return words;
}
