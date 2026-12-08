import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/measure.dart';

/// A song turned into other forms, and how the package reads it:
///
/// * ChordPro: [chordsOverLyricsToChordPro], measured in the typed font or
///   by columns, to compare.
/// * Words: [plainLyrics], for search or for singers.
/// * Info: [SongInfo], every directive.
/// * Lines: [parseChordPro], line by line, for building your own layout.
class ExportPage extends StatelessWidget {
  final String text;

  const ExportPage({super.key, required this.text});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 4,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Export and inspect'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'ChordPro'),
            Tab(text: 'Words'),
            Tab(text: 'Info'),
            Tab(text: 'Lines'),
          ],
        ),
      ),
      body: TabBarView(
        children: [
          _ChordProTab(text: text),
          _TextTab(
            note:
                'plainLyrics: the words without chords, chord-only lines or '
                'bar lines. Use it for search, or to share the words.',
            text: plainLyrics(text),
          ),
          _InfoTab(info: SongInfo.of(text)),
          _LinesTab(lines: parseChordPro(text)),
        ],
      ),
    ),
  );
}

class _ChordProTab extends StatefulWidget {
  final String text;

  const _ChordProTab({required this.text});

  @override
  State<_ChordProTab> createState() => _ChordProTabState();
}

class _ChordProTabState extends State<_ChordProTab> {
  bool _measured = true;

  @override
  Widget build(BuildContext context) {
    final out = chordsOverLyricsToChordPro(
      widget.text,
      measure: _measured ? measureIn(typedStyle) : null,
    );
    return _TextTab(
      note: _measured
          ? 'Measured in the phone\'s font, as songs typed in a notes app '
                'were lined up: each chord goes on the letter it was typed '
                'over.'
          : 'By columns: right for songs typed in a monospaced font, such as '
                'a website\'s <pre> text. A notes-app song may get chords a '
                'letter or two off.',
      text: out,
      header: SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Measured')),
          ButtonSegment(value: false, label: Text('By columns')),
        ],
        selected: {_measured},
        onSelectionChanged: (s) => setState(() => _measured = s.first),
      ),
    );
  }
}

/// Text to read and copy, with a note on where it came from.
class _TextTab extends StatelessWidget {
  final String note;
  final String text;
  final Widget? header;

  const _TextTab({required this.note, required this.text, this.header});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ?header,
        if (header != null) const SizedBox(height: 12),
        Text(note, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Card.outlined(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SelectableText(
              text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.copy_rounded),
            label: const Text('Copy'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Copied')));
            },
          ),
        ),
      ],
    );
  }
}

class _InfoTab extends StatelessWidget {
  final SongInfo info;

  const _InfoTab({required this.info});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(String name, Object? value) => ListTile(
      dense: true,
      title: Text(name),
      trailing: Text(
        value?.toString() ?? '—',
        style: theme.textTheme.bodyLarge,
      ),
    );
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        const ListTile(
          title: Text('SongInfo fields'),
          subtitle: Text('Short forms work too: {t:}, {st:}'),
        ),
        row('title', info.title),
        row('artist', info.artist),
        row('key', info.key),
        row('capo', info.capo),
        row('tempo', info.tempo),
        row('time', info.time),
        const Divider(),
        const ListTile(
          title: Text('info.all'),
          subtitle: Text('Every directive with a value, by name'),
        ),
        for (final e in info.all.entries) row(e.key, e.value),
      ],
    );
  }
}

/// [parseChordPro]'s reading of each line: its [LineType], and its chords
/// with where they are.
class _LinesTab extends StatelessWidget {
  final List<SongLine> lines;

  const _LinesTab({required this.lines});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: lines.length,
      itemBuilder: (context, i) {
        final line = lines[i];
        final (icon, what, detail) = switch (line.type) {
          LineType.label => (Icons.label_outline_rounded, 'label', line.label),
          LineType.empty => (Icons.space_bar_rounded, 'empty', ''),
          LineType.lyric => (
            Icons.notes_rounded,
            'lyric',
            [
              for (final s in line.segments)
                s.chord.isEmpty ? s.text : '[${s.chord}]${s.text}',
            ].join(),
          ),
          LineType.chordsOver => (
            Icons.vertical_align_top_rounded,
            line.lyric.isEmpty ? 'chordsOver (chords only)' : 'chordsOver',
            [
                  for (final m in line.marks)
                    m.isChord ? '${m.text}@${m.column}' : '"${m.text}"',
                ].join('  ') +
                (line.lyric.isEmpty ? '' : '\n${line.lyric}'),
          ),
        };
        return ListTile(
          dense: true,
          leading: Icon(icon),
          title: Text('$i · $what'),
          subtitle: detail.isEmpty
              ? null
              : Text(
                  detail,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
        );
      },
    );
  }
}
