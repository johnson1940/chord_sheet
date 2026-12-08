import 'package:chord_sheet/chord_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/chord_picker.dart';
import '../widgets/measure.dart';

// Three ways to edit a song. Each page pops with the new text when saved,
// or null when left without saving.

/// Editing on the sheet with [ChordSheetEditor]: it looks like the song;
/// tap a line to change it, exactly as typed. An empty song shows where to
/// start typing.
class SheetEditorPage extends StatefulWidget {
  final String text;

  const SheetEditorPage({super.key, required this.text});

  @override
  State<SheetEditorPage> createState() => _SheetEditorPageState();
}

class _SheetEditorPageState extends State<SheetEditorPage> {
  late final _song = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _song.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.text.isEmpty ? 'New song' : 'Edit on the sheet'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, _song.text),
          child: const Text('Save'),
        ),
      ],
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: ChordSheetEditor(
        controller: _song,
        fontSize: 18,
        hint: widget.text.isEmpty
            ? 'Type chords on the line above the words, or in [brackets]. '
                  'Start with {title: ...} to name the song.'
            : 'Tap a line to change it. Pinch with two fingers to zoom.',
      ),
    ),
  );
}

/// Editing the song as plain text in a [TextField] with a
/// [ChordTextController], which colours chord lines, [chords] and section
/// labels. The chips put common pieces at the cursor; the last one turns
/// chords typed above the words into [inline] chords.
class TextEditorPage extends StatefulWidget {
  final String text;

  const TextEditorPage({super.key, required this.text});

  @override
  State<TextEditorPage> createState() => _TextEditorPageState();
}

class _TextEditorPageState extends State<TextEditorPage> {
  late final _song = ChordTextController(text: widget.text);

  @override
  void dispose() {
    _song.dispose();
    super.dispose();
  }

  void _insert(String piece) {
    final sel = _song.selection;
    final text = _song.text;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    _song.value = TextEditingValue(
      text: text.replaceRange(start, end, piece),
      selection: TextSelection.collapsed(offset: start + piece.length),
    );
  }

  void _toInline() {
    // Measured in the font the chords were lined up in, so each chord lands
    // on the letter it was typed over, not just at its column.
    _song.text = chordsOverLyricsToChordPro(
      _song.text,
      measure: measureIn(typedStyle),
    );
  }

  @override
  Widget build(BuildContext context) {
    const pieces = {
      'Title': '{title: }',
      'Key': '{key: G}',
      'Capo': '{capo: 2}',
      'Chorus': '{c: Chorus}\n',
      'Chord': '[G]',
      'Bars': '| G | C | D | x2\n',
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit as text'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _song.text),
            child: const Text('Save'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final MapEntry(key: name, value: piece) in pieces.entries)
                  ActionChip(
                    label: Text(name),
                    onPressed: () => _insert(piece),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.swap_vert_rounded, size: 18),
                  label: const Text('Chords above → [inline]'),
                  onPressed: _toInline,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: TextField(
              controller: _song,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              keyboardType: TextInputType.multiline,
              style: typedStyle.copyWith(fontSize: 16, height: 1.35),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.all(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Adding chords by tapping letters, with a [SongSheet]: each line's words,
/// with its chords on their letters. Tap a letter to put a chord there or
/// change, move or remove it. Lines of only chords are chips. Lines not
/// changed keep their exact text; changed ones are written back with
/// [inline] chords.
class TapEditorPage extends StatefulWidget {
  final String text;
  final String songKey;

  const TapEditorPage({super.key, required this.text, required this.songKey});

  @override
  State<TapEditorPage> createState() => _TapEditorPageState();
}

class _TapEditorPageState extends State<TapEditorPage> {
  // Chords typed above the words are matched to letters by measuring them
  // in the font they were lined up in.
  late SongSheet _sheet = SongSheet.parse(
    widget.text,
    measure: measureIn(typedStyle),
  );

  String get _key => widget.songKey.isEmpty ? 'C' : widget.songKey;

  Future<void> _tapLetter(int line, int at) async {
    final current = _sheet.lines[line].chords[at];
    final pick = await showChordPicker(
      context,
      current: current,
      songKey: _key,
      used: _sheet.chordsUsed,
      canMove: current != null,
    );
    setState(() {
      _sheet = switch (pick) {
        UseChord(:final chord) => _sheet.withChord(line, at, chord),
        RemoveChord() => _sheet.withChord(line, at, null),
        MoveChord(:final by) => _sheet.moveChord(line, at, at + by),
        null => _sheet,
      };
    });
  }

  Future<void> _tapRow(int line, int index) async {
    final row = _sheet.lines[line].row!;
    final current = index < row.length ? row[index] : null;
    final pick = await showChordPicker(
      context,
      current: current,
      songKey: _key,
      used: _sheet.chordsUsed,
    );
    setState(() {
      _sheet = switch (pick) {
        UseChord(:final chord) => _sheet.withRowChord(line, index, chord),
        RemoveChord() => _sheet.withRowChord(line, index, null),
        _ => _sheet,
      };
    });
  }

  Future<void> _addRow() async {
    final pick = await showChordPicker(
      context,
      songKey: _key,
      used: _sheet.chordsUsed,
    );
    if (pick case UseChord(:final chord)) {
      setState(() => _sheet = _sheet.insertRow(_sheet.lines.length, chord));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final edited = _sheet.lines.where((l) => l.edited).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add chords by tapping'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _sheet.text),
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Tap a letter to add a chord over it, or tap a chord to change, '
            'move or remove it. $edited line${edited == 1 ? '' : 's'} '
            'changed; the others keep their exact text.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final (i, line) in _sheet.lines.indexed)
            if (line.canHoldChords)
              _LetterLine(
                words: line.words!,
                chords: line.chords,
                edited: line.edited,
                onTap: (at) => _tapLetter(i, at),
              )
            else if (line.isChordRow)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (j, item) in line.row!.indexed)
                      ActionChip(
                        label: Text(item),
                        onPressed: () => _tapRow(i, j),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Chord'),
                      onPressed: () => _tapRow(i, line.row!.length),
                    ),
                  ],
                ),
              )
            else
              // A blank line or a {directive}: shown as it is, not editable.
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  line.text.join('\n'),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add a line of chords at the end'),
              onPressed: _addRow,
            ),
          ),
        ],
      ),
    );
  }
}

/// A line of words, each letter tappable, with chords over their letters.
/// One more place past the end takes a chord after the words.
class _LetterLine extends StatelessWidget {
  final String words;
  final Map<int, String> chords;
  final bool edited;
  final ValueChanged<int> onTap;

  const _LetterLine({
    required this.words,
    required this.chords,
    required this.edited,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const size = 22.0; // big letters are easier to tap
    final lyric = typedStyle.copyWith(fontSize: size);
    final chord = lyric.copyWith(
      fontSize: size * 0.8,
      fontWeight: FontWeight.w700,
      color: scheme.secondary,
    );
    final last = [
      words.length,
      ...chords.keys.map((k) => k + 1),
    ].reduce((a, b) => a > b ? a : b);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            width: 3,
            color: edited ? scheme.tertiary : Colors.transparent,
          ),
        ),
      ),
      padding: const EdgeInsets.only(left: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var at = 0; at <= last; at++)
              InkWell(
                onTap: () => onTap(at),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // The letter sets the width; the chord sits over it
                    // without pushing the letters apart.
                    Padding(
                      padding: const EdgeInsets.only(top: size),
                      child: Text(
                        at < words.length ? words[at] : '  ',
                        style: lyric,
                      ),
                    ),
                    if (chords[at] case final c?)
                      Positioned(
                        left: 0,
                        top: 0,
                        child: Text(c, style: chord, softWrap: false),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
