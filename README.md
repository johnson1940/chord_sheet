# chord_sheet

Songs with chords are shared as plain text: chords typed on the line above
the words in a notes app or a chat message, copied from a chord website, or
written in `[brackets]` (ChordPro). Put that text in a Flutter `Text` widget
and it falls apart. Phone fonts are proportional, so the chords drift off
the words they belong to. Long lines wrap and leave their chords behind.
Changing the key means rewriting every chord by hand.

**chord_sheet** shows these songs as a proper chord sheet, with every chord
over the letter it was typed above. People can transpose, zoom and edit the
song on the phone without breaking it. Chords above the words, chords in
brackets, or both in one song: it reads them as they come.

```
{c: Verse 1}
G                 G7          C          G
Amazing grace, how sweet the sound
[G]'Twas grace that [G7]taught my [C]heart to [G]fear
| G | C | G | D | x2
```

| In the key of G | Transposed to F |
|:-:|:-:|
| ![Amazing Grace in G, with chords above the lyrics](https://pub.dev/packages/chord_sheet/versions/0.1.0/gen-res/gen/doc/screenshots/song.webp) | ![Amazing Grace transposed to F, with the original chords shown](https://pub.dev/packages/chord_sheet/versions/0.1.0/gen-res/gen/doc/screenshots/transposed.webp) |

* **Chords stay where they were typed.** Chords above the words are lined up
  in the phone's own (proportional) font, the way they were typed, so each
  chord stays over the same letter. Long lines wrap before a word, and the
  chords go with their words.
* **Transpose, spelled for the key.** Chords get flats in flat keys and
  sharps in sharp keys: Bb in F, A# in F#. The key comes from `{key:}`, or
  `detectKey` guesses it from the chords.
* **Chord-only lines** with bar lines and repeats: `| G | C | x2`.
* **Paste from anywhere.** Songs copied from websites, Word or another
  phone keep all their chords, whatever line breaks or invisible
  characters came with them. Chord-site notation like `(G)`, `Am(maj7)`,
  `C°`, `G6/9` and `|: ... :| (2x)` is understood.
* **Pinch to zoom** with two fingers. Scrolling and taps work as usual.
* **Words only**, for singers: chords and chord-only lines are left out.
* **Edit on the sheet.** `ChordSheetEditor` looks like the sheet. Tap a line
  and its chord line and words open together, exactly as typed. Only the
  lines you change are rewritten.
* **Sections** however they are written: `{c: Verse 1}`, `{sov}`, `{soc}`,
  `[Chorus]`, `Verse 2:`, `Stanza 1:`, `CHORUS`, `(Bridge)`, and names in
  other languages (Estribillo, Pallavi, Mukhda, Antara).
* **Song info** from ChordPro directives: title, artist, key, capo, tempo,
  time.
* **No platform code.** It depends only on Flutter and material_ui.
* **Works with either Material.** Apps that have moved to
  `package:material_ui` and apps still on `package:flutter/material.dart`
  both work, and the song views follow the app's own theme.

## Install

```sh
flutter pub add chord_sheet
```

```dart
import 'package:chord_sheet/chord_sheet.dart';
```

It works on Android, iOS, web, Windows, macOS and Linux, in apps on
`package:material_ui` or still on `package:flutter/material.dart`.

## Show a song

The view is as tall as the song, so put it in a scroll view.

```dart
import 'package:chord_sheet/chord_sheet.dart';

SingleChildScrollView(
  padding: const EdgeInsets.all(16),
  child: ChordSheetView(
    song: song,
    transpose: 2,            // semitones; negative goes down
    showChords: true,        // false: words only
    onChordTap: (chord) {},  // the chord as shown, transposed
    highlight: (line: 3, chord: 0), // e.g. the chord being played
  ),
)
```

The text size starts at `fontSize` and changes when the user pinches. Use
`onFontSizeChanged` to save it, `minFontSize` and `maxFontSize` to limit
it, and `pinchToZoom: false` to turn pinching off.

## Edit a song

```dart
final song = TextEditingController(text: text);

SingleChildScrollView(
  child: ChordSheetEditor(controller: song),
)
```

Changes go into the controller as they are typed. Listen to it to save them.

Everything the editor says can be translated with `ChordSheetEditorTexts`:

```dart
ChordSheetEditor(
  controller: song,
  hint: 'Toca una línea para cambiarla.',
  texts: const ChordSheetEditorTexts(done: 'Listo', undo: 'Deshacer'),
)
```

To colour chords in an ordinary text field instead, use
`ChordTextController`, a `TextEditingController` that colours chord lines,
chords and section labels:

```dart
TextField(controller: ChordTextController(text: text), maxLines: null)
```

## Work with chords

```dart
transposeChord('Bb/D', 2);                 // 'C/E'
transposeChord('G#', 2, spelling: Spelling.flats); // 'Bb'
transposeKey('F', 2);                      // 'G'
spellingForKey('F');                       // Spelling.flats
detectKey(song);                           // scored from all the chords
chordsInKey('G');                          // G, Am, Bm, C, D, Em, F#dim

final info = SongInfo.of(song);
info.title; info.key; info.capo; info.tempo; info.all['album'];

for (final line in parseChordPro(song)) {
  switch (line.type) {
    case LineType.label:      // {c: Chorus}
    case LineType.chordsOver: // chords typed above the words
    case LineType.lyric:      // words, with [inline] chords in segments
    case LineType.empty:
  }
}

plainLyrics(song);                 // words only, e.g. for search
chordsOverLyricsToChordPro(text);  // chords above words → [inline] chords
```

`detectKey` scores every key against all the song's chords, so a song in G
that opens on Em still comes out in G. It is a guess: a `{key:}` in the
song wins over it in the song views.

`chordsOverLyricsToChordPro` puts each chord at its column, which suits songs
typed in a monospaced font. For songs typed in a notes app, pass `measure`
(the width of text in the font they were typed in, e.g. from a
`TextPainter`) and each chord goes on the letter it was typed over.

`SongSheet` is a model for an editor where chords are added by tapping
letters: `SongSheet.parse(text, measure: ...)`, then `withChord`,
`moveChord` and `.text`. Lines that weren't changed keep their exact text.

## Look

Fonts and colours come from the app's `Theme`. Change any of them with
`ChordSheetStyle`:

```dart
ChordSheetView(
  song: song,
  style: const ChordSheetStyle(
    chordColor: Colors.deepOrange,
    typedFontFamily: 'Roboto', // the font chords above the words were lined up in
    showOriginalChord: false,  // no "A (G)" when transposed
  ),
)
```

`typedFontFamily` matters most. Chords typed above the words were lined up in
some font, usually the phone's own, which is the default. If your songs come
from somewhere else, give the family your app bundles. For a monospaced
source such as a website's `<pre>` text, give a monospaced font.

## Why chord_sheet

* **Made for songs as people really share them.** Paste a song from a
  website, a notes app, Word or a message, and it shows as a chord sheet:
  chords above the words, `[inline]` chords, section headings, bar lines and
  repeats, whatever line breaks or invisible characters came with it.
* **Musically correct.** Transposed chords are spelled the way the key
  writes them, and the key is worked out from all of a song's chords, not
  just the first one.
* **Readable on a phone.** Chords stay over their letters in the phone's
  own font, long lines wrap with their chords, and a pinch zooms the text
  while the words under your fingers stay put.
* **Edits without breaking anything.** Only the lines that are changed are
  rewritten, so the spacing that lines chords up is never lost.
* **Fits your app.** It follows your theme, works with either Material
  package, can be translated, and gives you the pieces to build your own
  layout.
* **Light and tested.** Pure Dart and Flutter, no platform code, one
  dependency, and over a hundred tests, including songs pasted from many
  sources and in many scripts.

## Example

`example/` is an app that uses every part of the package: a song library
with search, the song view with all its options, the three editors, export,
a chord lab and a long song in a lazy list. See `example/README.md`. To run
it:

```sh
cd example
flutter create .   # only if android/ and ios/ are missing
flutter run
```

## Roadmap

Ideas for what comes next. Tell us which you would use most:

* Chord diagrams for guitar, ukulele and piano
* Auto-scroll at a set speed or the song's tempo
* Nashville numbers, Roman numerals, Do-Re-Mi and German (H) note names
* Capo built into the view, with a suggestion for the easiest shapes
* Importing Ultimate Guitar, OnSong and OpenSong songs, and ChordPro tabs
  and grids
* A two-column layout for tablets, and printing

## Feedback and issues

[GitHub repository](https://github.com/johnson1940/chord_sheet) · [Report an issue](https://github.com/johnson1940/chord_sheet/issues)

Found a song that doesn't show right, or something that doesn't work as
you expect? Please include the following in your issue:

* the few lines of the song that go wrong (a short excerpt, or a song of
  your own, rather than a whole copyrighted song),
* what you expected and what you saw, with a screenshot if you can,
* your Flutter version (`flutter --version`) and the platform.

Questions and ideas are welcome there too.

## Contributing

Contributions are welcome, from a typo fix to a new feature. To make one:

1. Open an issue first for anything bigger than a small fix, so we can
   agree on the approach.
2. Fork the repository and make your change on a branch.
3. Add a test that shows the change: a song that was read wrong, or the
   new behaviour.
4. Check that everything passes, in the package and in the example:

   ```sh
   dart format .
   flutter analyze
   flutter test
   cd example && flutter analyze && flutter test
   ```

5. Add a line to `CHANGELOG.md` and open a pull request.

Please keep songs in code, tests and issues to ones in the public domain or
written for the purpose, as the samples in `example/` are.

## License

MIT. See [LICENSE](LICENSE).
