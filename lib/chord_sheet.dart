/// Songs with chords for Flutter: read them (chords typed above the words,
/// or in [brackets]), transpose them, show them, and edit them.
///
/// * [parseChordPro] turns a song's text into lines; [transposeChord],
///   [transposeKey], [spellingForKey] and [detectKey] work on chords.
/// * [SongInfo.of] reads `{title:}`, `{key:}`, `{capo:}` and the like.
/// * [ChordSheetView] shows a song, with pinch zoom.
/// * [ChordSheetEditor] edits a song on the sheet: tap a line to change it.
/// * [ChordTextController] colours chords in any [TextField].
library;

export 'src/chord_text_controller.dart';
export 'src/chords.dart';
export 'src/editor.dart';
export 'src/pinch_zoom.dart';
export 'src/song_info.dart';
export 'src/song_sheet.dart';
export 'src/style.dart';
export 'src/view.dart';
