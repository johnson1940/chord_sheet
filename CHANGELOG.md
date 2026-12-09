## 0.1.1

* Fix the screenshot links in the pub.dev README.

## 0.1.0

First release.

**Reading songs**

* `parseChordPro`: chords typed above the words (lined up with spaces, as in
  a notes app) and chords in `[brackets]`, mixed in one song; section labels
  (`{c: Chorus}`, `{soc}`); lines of only chords with bar lines and repeats
  (`| G | C | x2`, `|: D A :| (2x)`).
* Section headings as chord sites write them: `[Chorus]`, `[Verse 1]`,
  `Verse 2:`, `Stanza 1:`, `CHORUS`, `(Bridge)`, `Repeat chorus`, and names
  in other languages (Estribillo, Refrão; Pallavi, Charanam, Mukhda, Antara,
  Sthayi). `sectionHeading`. Every ChordPro section: `{sov}`, `{soc}`,
  `{sob}`, `{start_of_intro}` and the like.
* Songs pasted from anywhere: every kind of line break (`\r\n`, `\r`, the
  Unicode line and paragraph separators, Word's `\v`), and zero-width
  characters next to chords.
* Chord names including `Am(maj7)`, `A7(b9)`, `C°`, `Bø`, `A+`, `G6/9`, and
  optional chords in brackets: `(G)`.
* `SongInfo.of`: `{title:}`, `{artist:}`, `{key:}`, `{capo:}`, `{tempo:}`,
  `{time:}` and any other directive.

**Chords and keys**

* `transposeChord`, `transposeKey`, `spellingForKey`: transposed chords are
  spelled as the key does (Bb in F, A# in F#). Words like "Chorus" are left
  alone.
* `detectKey` scores every major and minor key against all of a song's
  chords, so a song in G that opens on Em still comes out in G.
* `chordsInKey`, `noteNames`, `chordTypes`, `splitChord`.
* `chordsOverLyricsToChordPro`: chords above the words to `[inline]` chords,
  by column or, with `measure`, on the letter each was typed over in a
  proportional font. `plainLyrics`: the words only, for search.

**Widgets**

* `ChordSheetView`: shows a song, transposed, chords or words only, a chord
  highlighted, chords tappable. Pinch to zoom inside a scroll view: the page
  holds still and the words between the fingers stay under them; trackpad
  pinch and Ctrl/⌘ + mouse wheel zoom too.
* `ChordSheetEditor`: edits a song on the sheet; tap a line to change it, as
  typed. Everything it says can be translated with `ChordSheetEditorTexts`.
* `ChordTextController`: colours chords and labels in any `TextField`.
* `SongSheet`: a song as words with chords on letters, to add, move and take
  off chords; lines not changed keep their exact text.
* `ChordSheetLine`, `SheetLook`, `PinchZoom` and `lyricsOnly` for building
  your own layout, such as a lazy list for long songs.
* `ChordSheetStyle`: fonts and colours, from the app's theme by default.
* Works in apps on `package:material_ui` and in apps still on
  `package:flutter/material.dart`, following that app's theme.
