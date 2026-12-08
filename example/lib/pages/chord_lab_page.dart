import 'package:chord_sheet/chord_sheet.dart';
import 'package:material_ui/material_ui.dart';

import 'long_song_page.dart';

/// The chord functions, to try out: [transposeChord] with each [Spelling],
/// [transposeKey], [spellingForKey], [chordsInKey], [detectKey] and
/// [isChordLine].
class ChordLabPage extends StatelessWidget {
  const ChordLabPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chord lab')),
    body: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        const _TransposeCard(),
        const _KeyCard(),
        const _DetectCard(),
        Card(
          child: ListTile(
            leading: const Icon(Icons.view_list_rounded),
            title: const Text('A long song in a lazy list'),
            subtitle: const Text(
              'Build your own layout: ChordSheetLine, SheetLook, PinchZoom, '
              'lyricsOnly',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LongSongPage()),
            ),
          ),
        ),
      ],
    ),
  );
}

class _LabCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _LabCard({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A big, coloured result.
class _Result extends StatelessWidget {
  final String text;

  const _Result(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.headlineSmall?.copyWith(
        color: theme.colorScheme.secondary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _TransposeCard extends StatefulWidget {
  const _TransposeCard();

  @override
  State<_TransposeCard> createState() => _TransposeCardState();
}

class _TransposeCardState extends State<_TransposeCard> {
  final _chord = TextEditingController(text: 'Bb/D');
  double _steps = 2;
  Spelling _spelling = Spelling.either;

  @override
  void dispose() {
    _chord.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chord = _chord.text.trim();
    final steps = _steps.round();
    final valid = isChordToken(chord);
    return _LabCard(
      title: 'Transpose a chord',
      subtitle: 'transposeChord(chord, steps, spelling: ...)',
      children: [
        TextField(
          controller: _chord,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Chord',
            helperText: valid
                ? 'isChordToken: yes'
                : 'isChordToken: no (left as it is when transposed)',
            border: const OutlineInputBorder(),
          ),
        ),
        Row(
          children: [
            Text('${steps > 0 ? '+' : ''}$steps'),
            Expanded(
              child: Slider(
                value: _steps,
                min: -11,
                max: 11,
                divisions: 22,
                label: '$steps',
                onChanged: (v) => setState(() => _steps = v),
              ),
            ),
          ],
        ),
        SegmentedButton<Spelling>(
          segments: const [
            ButtonSegment(value: Spelling.either, label: Text('As written')),
            ButtonSegment(value: Spelling.sharps, label: Text('Sharps')),
            ButtonSegment(value: Spelling.flats, label: Text('Flats')),
          ],
          selected: {_spelling},
          onSelectionChanged: (s) => setState(() => _spelling = s.first),
        ),
        const SizedBox(height: 12),
        _Result(
          '$chord → ${transposeChord(chord, steps, spelling: _spelling)}',
        ),
      ],
    );
  }
}

/// Every major and minor key, by its usual name.
const _keys = [
  'C', 'Db', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B', //
  'Cm', 'C#m', 'Dm', 'Ebm', 'Em', 'Fm', 'F#m', 'Gm', 'G#m', 'Am', 'Bbm', 'Bm',
];

class _KeyCard extends StatefulWidget {
  const _KeyCard();

  @override
  State<_KeyCard> createState() => _KeyCardState();
}

class _KeyCardState extends State<_KeyCard> {
  String _key = 'F';
  int _steps = 0;

  @override
  Widget build(BuildContext context) {
    final moved = transposeKey(_key, _steps);
    final spelling = spellingForKey(moved);
    return _LabCard(
      title: 'Keys',
      subtitle: 'transposeKey, spellingForKey, chordsInKey',
      children: [
        Row(
          children: [
            DropdownButton<String>(
              value: _key,
              items: [
                for (final k in _keys)
                  DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (k) => setState(() => _key = k!),
            ),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.remove_rounded),
              onPressed: () => setState(() => _steps--),
            ),
            Text('${_steps > 0 ? '+' : ''}$_steps'),
            IconButton(
              icon: const Icon(Icons.add_rounded),
              onPressed: () => setState(() => _steps++),
            ),
          ],
        ),
        _Result('$_key ${_steps >= 0 ? '+' : ''}$_steps → $moved'),
        Text(
          'Written with ${switch (spelling) {
            Spelling.flats => 'flats',
            Spelling.sharps => 'sharps',
            Spelling.either => 'no sharps or flats',
          }}',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [for (final c in chordsInKey(moved)) Chip(label: Text(c))],
        ),
      ],
    );
  }
}

class _DetectCard extends StatefulWidget {
  const _DetectCard();

  @override
  State<_DetectCard> createState() => _DetectCardState();
}

class _DetectCardState extends State<_DetectCard> {
  final _song = TextEditingController(
    text:
        'Em            C\n'
        'Out on the morning road\n'
        'G                  D\n'
        'Dust on my travelling shoes\n'
        '[C]Keep on [D]walking [G]home',
  );

  @override
  void dispose() {
    _song.dispose();
    super.dispose();
  }

  /// What the old guess, the first chord, would have said.
  static String _firstChord(String text) {
    final m = RegExp(r'\[([^\]]+)\]')
        .allMatches(chordsOverLyricsToChordPro(text));
    return m
            .map((m) => m.group(1)!)
            .where((c) => splitChord(c) != null)
            .firstOrNull ??
        '—';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = _song.text;
    final lines = text.split('\n');
    return _LabCard(
      title: 'Guess the key',
      subtitle:
          'detectKey scores every key against all the chords, not just the '
          'first one. isChordLine tells chord lines from words.',
      children: [
        TextField(
          controller: _song,
          onChanged: (_) => setState(() {}),
          maxLines: null,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        _Result('Key: ${detectKey(text).isEmpty ? '—' : detectKey(text)}'),
        Text(
          'The first chord alone would say ${_firstChord(text)}',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        for (final line in lines)
          if (line.trim().isNotEmpty)
            Row(
              children: [
                Icon(
                  isChordLine(line)
                      ? Icons.music_note_rounded
                      : Icons.notes_rounded,
                  size: 16,
                  color: isChordLine(line)
                      ? theme.colorScheme.secondary
                      : theme.colorScheme.outline,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    line,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
      ],
    );
  }
}
