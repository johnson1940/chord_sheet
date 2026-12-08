# chord_sheet example

An app that uses everything chord_sheet does, with four sample songs that
between them use every way of writing a song the package reads.

| Screen | What it shows | API |
|---|---|---|
| Songs | Search by words (not chords); each song's key, given or guessed | `plainLyrics`, `SongInfo`, `detectKey` |
| A song | Transpose (saved per song), capo, words only, pinch zoom (size saved), text size, chord colour, monospaced typing, original chord when transposed, tap a chord, play along with a highlighted chord | `ChordSheetView`, `ChordSheetStyle`, `transposeKey`, `chordsInKey`, `splitChord`, `chordTypes`, `parseChordPro` |
| Edit on the sheet | Tap a line to change it; a new song starts here | `ChordSheetEditor` |
| Edit as text | Coloured chords in a text field; insert pieces; chords above → [inline] | `ChordTextController`, `chordsOverLyricsToChordPro(measure:)` |
| Add chords by tapping | Tap a letter to add, change, move or remove a chord; chord-only lines as chips | `SongSheet`, `noteNames`, `chordTypes`, `chordsInKey` |
| Export and inspect | ChordPro measured vs by columns, words only, every directive, how each line was read | `chordsOverLyricsToChordPro`, `plainLyrics`, `SongInfo.all`, `parseChordPro` |
| Chord lab | Transpose any chord with each spelling; keys and their chords; guess a key | `transposeChord`, `Spelling`, `isChordToken`, `transposeKey`, `spellingForKey`, `chordsInKey`, `detectKey`, `isChordLine` |
| A long song | Your own layout: a lazy list of lines that zooms | `ChordSheetLine`, `SheetLook`, `PinchZoom`, `lyricsOnly` |

## Run it

```sh
flutter create .   # only if android/ and ios/ are missing
flutter run
```

`flutter test` opens every screen on a phone-sized screen and uses its
controls.
