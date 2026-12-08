import 'package:chord_sheet/chord_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// What was picked in [showChordPicker].
sealed class ChordPick {
  const ChordPick();
}

class UseChord extends ChordPick {
  final String chord;
  const UseChord(this.chord);
}

class RemoveChord extends ChordPick {
  const RemoveChord();
}

/// Move the chord one letter left (-1) or right (+1).
class MoveChord extends ChordPick {
  final int by;
  const MoveChord(this.by);
}

/// A bottom sheet to choose a chord: from the song's key ([chordsInKey]),
/// from the chords already used, or built from a root ([noteNames]) and a
/// kind ([chordTypes]).
Future<ChordPick?> showChordPicker(
  BuildContext context, {
  String? current,
  required String songKey,
  List<String> used = const [],
  bool canMove = false,
}) => showModalBottomSheet<ChordPick>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _ChordPicker(
    current: current,
    songKey: songKey,
    used: used,
    canMove: canMove,
  ),
);

class _ChordPicker extends StatefulWidget {
  final String? current;
  final String songKey;
  final List<String> used;
  final bool canMove;

  const _ChordPicker({
    required this.current,
    required this.songKey,
    required this.used,
    required this.canMove,
  });

  @override
  State<_ChordPicker> createState() => _ChordPickerState();
}

class _ChordPickerState extends State<_ChordPicker> {
  late String _root;
  late String _suffix;

  @override
  void initState() {
    super.initState();
    // Start from the chord being changed, else the key's home chord.
    final parts =
        splitChord(widget.current ?? '') ??
        splitChord(widget.songKey) ??
        (root: 'C', suffix: '');
    _root = parts.root;
    _suffix = parts.suffix;
  }

  String get _chord => '$_root$_suffix';

  void _pick(ChordPick pick) => Navigator.pop(context, pick);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inKey = chordsInKey(widget.songKey);
    final spelling = spellingForKey(widget.songKey);
    final roots = noteNames(spelling);

    Widget section(String title, List<Widget> chips) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: chips),
        ],
      ),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Text(
                _chord,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (inKey.isNotEmpty)
              section('In the key of ${widget.songKey}', [
                for (final c in inKey)
                  ActionChip(
                    label: Text(c),
                    onPressed: () => _pick(UseChord(c)),
                  ),
              ]),
            if (widget.used.isNotEmpty)
              section('Used in this song', [
                for (final c in widget.used)
                  ActionChip(
                    label: Text(c),
                    onPressed: () => _pick(UseChord(c)),
                  ),
              ]),
            section('Root', [
              for (final r in roots)
                ChoiceChip(
                  label: Text(r),
                  selected: r == _root,
                  onSelected: (_) => setState(() => _root = r),
                ),
            ]),
            section('Kind', [
              for (final t in chordTypes)
                ChoiceChip(
                  label: Text(t.name),
                  selected: t.suffix == _suffix,
                  onSelected: (_) => setState(() => _suffix = t.suffix),
                ),
            ]),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.current != null) ...[
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Remove'),
                    onPressed: () => _pick(const RemoveChord()),
                  ),
                  if (widget.canMove) ...[
                    IconButton(
                      tooltip: 'One letter left',
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: () => _pick(const MoveChord(-1)),
                    ),
                    IconButton(
                      tooltip: 'One letter right',
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: () => _pick(const MoveChord(1)),
                    ),
                  ],
                ],
                const Spacer(),
                FilledButton(
                  onPressed: () => _pick(UseChord(_chord)),
                  child: Text('Use $_chord'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
