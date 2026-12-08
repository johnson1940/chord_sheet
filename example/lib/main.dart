import 'package:material_ui/material_ui.dart';

import 'pages/library_page.dart';
import 'songs.dart';

/// Everything chord_sheet does, screen by screen:
///
/// * Songs ([LibraryPage]): search by words with `plainLyrics`, key shown
///   from `{key:}` or guessed with `detectKey`.
/// * A song (`SongPage`): `ChordSheetView` with transpose, capo, words only,
///   pinch zoom, styles, tapping chords and a highlighted chord to play along.
/// * Three editors: `ChordSheetEditor` (on the sheet), `ChordTextController`
///   (as text) and `SongSheet` (tap a letter to add a chord).
/// * Export: `chordsOverLyricsToChordPro` (measured or by columns),
///   `plainLyrics`, `SongInfo` and `parseChordPro`.
/// * Chord lab: `transposeChord`, `transposeKey`, `spellingForKey`,
///   `chordsInKey`, `detectKey`, `isChordLine` to try out.
/// * A long song: `ChordSheetLine`, `SheetLook` and `PinchZoom` in a lazy
///   list.
void main() => runApp(ExampleApp(library: SongLibrary.withSamples()));

class ExampleApp extends StatelessWidget {
  final SongLibrary library;

  const ExampleApp({super.key, required this.library});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'chord_sheet',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.indigo,
      brightness: Brightness.dark,
    ),
    home: LibraryPage(library: library),
  );
}
