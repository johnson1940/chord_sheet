import 'dart:async';

import 'package:chord_sheet/chord_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../songs.dart';
import 'editors.dart';
import 'export_page.dart';

/// One song in a [ChordSheetView], with every option the view has:
/// transpose (saved per song), a capo, words only, pinch zoom (the size is
/// saved through `onFontSizeChanged`), styles, tapping a chord, and a
/// highlighted chord that moves with the tempo to play along.
class SongPage extends StatefulWidget {
  final SongLibrary library;
  final String songId;

  const SongPage({super.key, required this.library, required this.songId});

  @override
  State<SongPage> createState() => _SongPageState();
}

/// Chord colours to try, null being the theme's.
const _chordColors = <Color?>[
  null,
  Colors.deepOrange,
  Colors.teal,
  Colors.pink,
];

class _SongPageState extends State<SongPage> {
  /// The capo the player puts on. Chords are shown as the shapes to play
  /// with it on, so the song still sounds in the key shown.
  int _capo = 0;
  bool _showChords = true;
  bool _pinchToZoom = true;
  bool _showOriginal = true;
  bool _monospaced = false;
  Color? _chordColor;

  Timer? _player;
  int _playing = 0;

  @override
  void dispose() {
    _player?.cancel();
    super.dispose();
  }

  Song? get _song => widget.library.byId(widget.songId);

  void _update(Song song) => widget.library.update(song);

  // ------------------------------------------------------------ play along

  /// Every chord of the song, in order, as [ChordPosition]s: its line as
  /// [parseChordPro] reads it, and which of that line's chords it is.
  static List<ChordPosition> _chordPositions(String text) => [
    for (final (i, line) in parseChordPro(text).indexed)
      for (
        var c = 0;
        c <
            line.segments.where((s) => s.chord.isNotEmpty).length +
                line.marks.where((m) => m.isChord).length;
        c++
      )
        (line: i, chord: c),
  ];

  void _togglePlay(Song song) {
    if (_player != null) return _stop();
    final positions = _chordPositions(song.text);
    if (positions.isEmpty) return;
    // One chord a bar: beats a bar from {time:}, at the {tempo:}.
    final info = song.info;
    final beats = int.tryParse(info.time?.split('/').first ?? '') ?? 4;
    final perChord = Duration(
      milliseconds: (60000 / (info.tempo ?? 90) * beats).round(),
    );
    setState(() => _playing = 0);
    _player = Timer.periodic(perChord, (_) {
      if (_playing + 1 >= positions.length) return _stop();
      setState(() => _playing++);
    });
  }

  void _stop() {
    _player?.cancel();
    setState(() => _player = null);
  }

  // --------------------------------------------------------------- editing

  Future<void> _edit(Song song, Widget Function(String text) page) async {
    _stop();
    final text = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => page(song.text)),
    );
    if (text != null) _update(song.copyWith(text: text));
  }

  // ------------------------------------------------------------ chord tap

  void _chordTapped(String chord, String shapesKey) {
    final parts = splitChord(chord);
    final kind = chordTypes
        .where((t) => t.suffix == parts?.suffix)
        .firstOrNull
        ?.name;
    final inKey = chordsInKey(shapesKey);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  chord,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: _chordColor ?? theme.colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (parts != null)
                  Text(
                    'Root ${parts.root}'
                    '${parts.suffix.isEmpty ? ', major' : ', ${kind ?? parts.suffix}'}',
                  ),
                if (inKey.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    inKey.contains(chord)
                        ? 'In the key of $shapesKey:'
                        : 'Not one of the chords of $shapesKey:',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final c in inKey)
                        Chip(
                          label: Text(c),
                          backgroundColor: c == chord
                              ? theme.colorScheme.secondaryContainer
                              : null,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.library,
      builder: (context, _) {
        final song = _song;
        if (song == null) return const Scaffold(); // deleted
        return _build(context, song);
      },
    );
  }

  Widget _build(BuildContext context, Song song) {
    final theme = Theme.of(context);
    final key = song.key;
    // The view shows chords moved by the transpose, then down by the capo:
    // the shapes to play with the capo on.
    final shown = song.transpose - _capo;
    final sounds = key.isEmpty ? '' : transposeKey(key, song.transpose);
    final shapes = key.isEmpty ? '' : transposeKey(key, shown);
    final positions = _chordPositions(song.text);
    final playing = _player != null && _playing < positions.length
        ? positions[_playing]
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(song.title),
        actions: [
          IconButton(
            tooltip: _player == null ? 'Play along' : 'Stop',
            icon: Icon(
              _player == null ? Icons.play_arrow_rounded : Icons.stop_rounded,
            ),
            onPressed: positions.isEmpty || !_showChords
                ? null
                : () => _togglePlay(song),
          ),
          PopupMenuButton<String>(
            onSelected: (action) => switch (action) {
              'sheet' => _edit(song, (t) => SheetEditorPage(text: t)),
              'text' => _edit(song, (t) => TextEditorPage(text: t)),
              'tap' => _edit(song, (t) => TapEditorPage(text: t, songKey: key)),
              'export' => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ExportPage(text: song.text)),
              ),
              _ => null,
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'sheet',
                child: ListTile(
                  leading: Icon(Icons.edit_note_rounded),
                  title: Text('Edit on the sheet'),
                  subtitle: Text('ChordSheetEditor'),
                ),
              ),
              PopupMenuItem(
                value: 'text',
                child: ListTile(
                  leading: Icon(Icons.text_fields_rounded),
                  title: Text('Edit as text'),
                  subtitle: Text('ChordTextController'),
                ),
              ),
              PopupMenuItem(
                value: 'tap',
                child: ListTile(
                  leading: Icon(Icons.touch_app_outlined),
                  title: Text('Add chords by tapping'),
                  subtitle: Text('SongSheet'),
                ),
              ),
              PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.ios_share_rounded),
                  title: Text('Export and inspect'),
                  subtitle: Text('ChordPro, words, info, lines'),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _TransposeBar(
        sounds: sounds,
        transpose: song.transpose,
        capo: _capo,
        showChords: _showChords,
        onTranspose: (t) => _update(song.copyWith(transpose: t)),
        onCapo: (c) => setState(() => _capo = c),
        onShowChords: (on) {
          if (!on) _stop();
          setState(() => _showChords = on);
        },
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _InfoChips(song: song),
            if (_capo > 0 && shapes.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Sounds in $sounds. With capo $_capo, play the $shapes '
                  'shapes shown below.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            _LookPanel(
              fontSize: song.fontSize,
              pinchToZoom: _pinchToZoom,
              showOriginal: _showOriginal,
              monospaced: _monospaced,
              chordColor: _chordColor,
              onFontSize: (s) => _update(song.copyWith(fontSize: s)),
              onPinchToZoom: (on) => setState(() => _pinchToZoom = on),
              onShowOriginal: (on) => setState(() => _showOriginal = on),
              onMonospaced: (on) => setState(() => _monospaced = on),
              onChordColor: (c) => setState(() => _chordColor = c),
            ),
            const SizedBox(height: 8),
            ChordSheetView(
              song: song.text,
              transpose: shown,
              songKey: key.isEmpty ? null : key,
              fontSize: song.fontSize,
              minFontSize: 12,
              maxFontSize: 40,
              pinchToZoom: _pinchToZoom,
              // Saved per song, so it opens at this size next time.
              onFontSizeChanged: (s) => _update(song.copyWith(fontSize: s)),
              showChords: _showChords,
              highlight: playing,
              onChordTap: (chord) => _chordTapped(chord, shapes),
              style: ChordSheetStyle(
                chordColor: _chordColor,
                showOriginalChord: _showOriginal,
                // Songs copied from a website's <pre> text were lined up
                // in a monospaced font.
                typedFontFamily: _monospaced ? 'monospace' : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the song says about itself ([SongInfo]), and its key: given by
/// `{key:}`, or guessed by [detectKey].
class _InfoChips extends StatelessWidget {
  final Song song;

  const _InfoChips({required this.song});

  @override
  Widget build(BuildContext context) {
    final info = song.info;
    const known = {
      'title', 't', 'artist', 'subtitle', 'st', //
      'key', 'capo', 'tempo', 'time',
    };
    // Section labels ({c: Ending}, {start_of_verse: Verse 2}) are part of
    // the song, not about it.
    bool isSection(String name) =>
        const {
          'c',
          'comment',
          'ci',
          'comment_italic',
          'cb',
          'comment_box',
        }.contains(name) ||
        name.startsWith('start_of_') ||
        name.startsWith('end_of_');
    final extra = {
      for (final e in info.all.entries)
        if (!known.contains(e.key) && !isSection(e.key)) e.key: e.value,
    };
    Widget chip(IconData icon, String text, {String? tooltip}) => Tooltip(
      message: tooltip ?? '',
      child: Chip(
        avatar: Icon(icon, size: 18),
        label: Text(text),
        visualDensity: VisualDensity.compact,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          if (info.artist case final artist?)
            chip(Icons.person_outline_rounded, artist),
          if (song.key.isNotEmpty)
            chip(
              Icons.music_note_rounded,
              song.keyIsGuessed
                  ? 'Key ${song.key} (guessed)'
                  : 'Key ${song.key}',
              tooltip: song.keyIsGuessed
                  ? 'No {key:} in the song: detectKey scored every key '
                        'against its chords'
                  : 'From {key:}',
            ),
          if (info.capo case final capo?)
            chip(Icons.straighten_rounded, 'Written for capo $capo'),
          if (info.tempo case final tempo?)
            chip(Icons.speed_rounded, '$tempo bpm'),
          if (info.time case final time?) chip(Icons.timer_outlined, time),
          for (final e in extra.entries)
            chip(Icons.label_outline_rounded, '${e.key}: ${e.value}'),
        ],
      ),
    );
  }
}

/// How the song looks: text size, pinch zoom, original chords when
/// transposed, the font chords were lined up in, and the chord colour.
class _LookPanel extends StatelessWidget {
  final double fontSize;
  final bool pinchToZoom;
  final bool showOriginal;
  final bool monospaced;
  final Color? chordColor;
  final ValueChanged<double> onFontSize;
  final ValueChanged<bool> onPinchToZoom;
  final ValueChanged<bool> onShowOriginal;
  final ValueChanged<bool> onMonospaced;
  final ValueChanged<Color?> onChordColor;

  const _LookPanel({
    required this.fontSize,
    required this.pinchToZoom,
    required this.showOriginal,
    required this.monospaced,
    required this.chordColor,
    required this.onFontSize,
    required this.onPinchToZoom,
    required this.onShowOriginal,
    required this.onMonospaced,
    required this.onChordColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      leading: const Icon(Icons.tune_rounded),
      title: const Text('Look'),
      subtitle: Text('Text size ${fontSize.round()}'),
      children: [
        Row(
          children: [
            const Icon(Icons.text_decrease_rounded, size: 18),
            Expanded(
              child: Slider(
                value: fontSize,
                min: 12,
                max: 40,
                onChanged: onFontSize,
              ),
            ),
            const Icon(Icons.text_increase_rounded, size: 18),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Pinch to zoom'),
          subtitle: const Text('Two fingers change the text size'),
          value: pinchToZoom,
          onChanged: onPinchToZoom,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show the original chord'),
          subtitle: const Text('"A (G)" when transposed'),
          value: showOriginal,
          onChanged: onShowOriginal,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Typed in a monospaced font'),
          subtitle: const Text(
            'For songs copied from a website; notes-app songs use the '
            'phone\'s font',
          ),
          value: monospaced,
          onChanged: onMonospaced,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              const Text('Chord colour'),
              const Spacer(),
              for (final c in _chordColors)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onChordColor(c),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: c ?? scheme.secondary,
                      child: c == chordColor
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Transpose up and down (tap the key to go back), the capo, and words only.
class _TransposeBar extends StatelessWidget {
  final String sounds;
  final int transpose;
  final int capo;
  final bool showChords;
  final ValueChanged<int> onTranspose;
  final ValueChanged<int> onCapo;
  final ValueChanged<bool> onShowChords;

  const _TransposeBar({
    required this.sounds,
    required this.transpose,
    required this.capo,
    required this.showChords,
    required this.onTranspose,
    required this.onCapo,
    required this.onShowChords,
  });

  @override
  Widget build(BuildContext context) {
    final steps = transpose == 0
        ? ''
        : ' (${transpose > 0 ? '+' : ''}$transpose)';
    return BottomAppBar(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Down a semitone',
            icon: const Icon(Icons.remove_rounded),
            onPressed: () => onTranspose(transpose - 1),
          ),
          Flexible(
            child: TextButton(
              onPressed: transpose == 0 ? null : () => onTranspose(0),
              child: Text(
                sounds.isEmpty ? 'No key' : 'Key $sounds$steps',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Up a semitone',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => onTranspose(transpose + 1),
          ),
          const Spacer(),
          PopupMenuButton<int>(
            tooltip: 'Capo',
            initialValue: capo,
            onSelected: onCapo,
            itemBuilder: (_) => [
              for (var c = 0; c <= 7; c++)
                PopupMenuItem(
                  value: c,
                  child: Text(c == 0 ? 'No capo' : 'Capo $c'),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Text(capo == 0 ? 'Capo' : 'Capo $capo'),
            ),
          ),
          IconButton(
            tooltip: showChords ? 'Words only' : 'Show chords',
            isSelected: !showChords,
            icon: const Icon(Icons.lyrics_outlined),
            selectedIcon: const Icon(Icons.lyrics_rounded),
            onPressed: () => onShowChords(!showChords),
          ),
        ],
      ),
    );
  }
}
