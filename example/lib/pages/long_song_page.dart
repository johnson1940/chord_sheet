import 'package:chord_sheet/chord_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// A long song laid out by hand, for when [ChordSheetView] (which builds
/// every line at once) isn't the right fit: [parseChordPro] reads the lines,
/// [SheetLook.of] sets how they look, and a lazy [ListView] builds only the
/// [ChordSheetLine]s on screen. [PinchZoom] zooms it, holding the list still
/// while two fingers are down; [lyricsOnly] gives the words only.
class LongSongPage extends StatefulWidget {
  const LongSongPage({super.key});

  @override
  State<LongSongPage> createState() => _LongSongPageState();
}

/// Fifty verses, alternating both ways of writing chords.
final _longSong = [
  for (var v = 1; v <= 50; v++)
    v.isOdd
        ? '{c: Verse $v}\n'
              'G                 C           G\n'
              'Verse number $v rolls along the line\n'
              'Em               D            G\n'
              'Every word in place, every chord in time\n'
        : '{c: Verse $v}\n'
              '[G]Verse number $v, the [C]chords are in [G]brackets\n'
              'And [Em]still they [D]line up [G]fine\n',
].join('\n');

class _LongSongPageState extends State<LongSongPage> {
  double _fontSize = 18;
  double _zoomFrom = 18;
  bool _pinching = false;
  bool _wordsOnly = false;
  int _transpose = 0;

  late final _lines = parseChordPro(_longSong);
  late final _key = detectKey(_longSong);

  @override
  Widget build(BuildContext context) {
    final lines = _wordsOnly ? lyricsOnly(_lines) : _lines;
    final look = SheetLook.of(
      context,
      const ChordSheetStyle(),
      fontSize: _fontSize,
      transpose: _transpose,
      spelling: spellingForKey(transposeKey(_key, _transpose)),
      // The song has chords typed above the words, so all of it is drawn in
      // the font those were lined up in.
      asTyped: lines.any((l) => l.type == LineType.chordsOver),
      onChordTap: (chord) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(chord))),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text('${lines.length} lines, built lazily'),
        actions: [
          IconButton(
            tooltip: 'Down a semitone',
            icon: const Icon(Icons.remove_rounded),
            onPressed: () => setState(() => _transpose--),
          ),
          Center(child: Text(transposeKey(_key, _transpose))),
          IconButton(
            tooltip: 'Up a semitone',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => setState(() => _transpose++),
          ),
          IconButton(
            tooltip: _wordsOnly ? 'Show chords' : 'Words only',
            icon: Icon(
              _wordsOnly ? Icons.music_note_rounded : Icons.lyrics_outlined,
            ),
            onPressed: () => setState(() => _wordsOnly = !_wordsOnly),
          ),
        ],
      ),
      body: PinchZoom(
        onStart: () => _zoomFrom = _fontSize,
        onScale: (scale) =>
            setState(() => _fontSize = (_zoomFrom * scale).clamp(12, 40)),
        onPinching: (on) => setState(() => _pinching = on),
        child: ListView.builder(
          // Hold the list still while pinching, so it doesn't scroll too.
          physics: _pinching ? const NeverScrollableScrollPhysics() : null,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          itemCount: lines.length,
          itemBuilder: (context, i) => ChordSheetLine.styled(lines[i], look),
        ),
      ),
    );
  }
}
