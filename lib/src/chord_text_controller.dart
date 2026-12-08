import 'package:material_ui/material_ui.dart';

import 'chords.dart';
import 'material_compat.dart';
import 'song_text.dart';

/// Shows song text in a text field the way the song screen shows it: chord
/// lines in the chord colour, [chords] in bold chord colour with faint
/// brackets, and section labels ({c: Chorus}) as headings. Only the look
/// changes: the text, its spaces and so where chords sit stay as typed.
///
/// Chord lines keep the words' weight: the song screen places each chord
/// where it falls in the line at that weight, so the editor shows it there
/// too.
class ChordTextController extends TextEditingController {
  ChordTextController({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final scheme = sheetThemeOf(context).colorScheme;
    final base = style ?? const TextStyle();
    final chordLine = base.copyWith(color: scheme.secondary);
    final chord = base.copyWith(
      color: scheme.secondary,
      fontWeight: FontWeight.w700,
    );
    final bracket = base.copyWith(
      color: scheme.secondary.withValues(alpha: 0.45),
    );
    final label = base.copyWith(
      color: scheme.primary,
      fontWeight: FontWeight.w700,
    );

    final runs = sheetRuns(text);
    final composing = withComposing && value.isComposingRangeValid
        ? value.composing
        : null;
    TextStyle styleOf(SheetRun run) => switch (run.kind) {
      SheetRunKind.words => base,
      SheetRunKind.chordLine => chordLine,
      SheetRunKind.chord => chord,
      SheetRunKind.bracket => bracket,
      SheetRunKind.label => label,
    };

    final spans = <TextSpan>[];
    for (final run in runs) {
      final s = styleOf(run);
      // The word being typed with the keyboard's suggestions is underlined,
      // as in any text field.
      final cuts = {
        run.start,
        run.end,
        if (composing != null) ...[
          composing.start.clamp(run.start, run.end),
          composing.end.clamp(run.start, run.end),
        ],
      }.toList()..sort();
      for (var i = 0; i + 1 < cuts.length; i++) {
        final (from, to) = (cuts[i], cuts[i + 1]);
        if (from == to) continue;
        final underlined =
            composing != null && from >= composing.start && to <= composing.end;
        spans.add(
          TextSpan(
            text: text.substring(from, to),
            style: underlined
                ? s.copyWith(decoration: TextDecoration.underline)
                : s,
          ),
        );
      }
    }
    return TextSpan(style: base, children: spans);
  }
}

enum SheetRunKind { words, chordLine, chord, bracket, label }

/// A stretch of song text drawn one way.
typedef SheetRun = ({int start, int end, SheetRunKind kind});

/// Splits song text into stretches by how the song screen shows them. The
/// stretches cover the whole text, in order.
List<SheetRun> sheetRuns(String text) {
  final runs = <SheetRun>[];
  void add(int start, int end, SheetRunKind kind) {
    if (end > start) runs.add((start: start, end: end, kind: kind));
  }

  // Lines end at any kind of line break (see songLines); the offsets stay
  // those of [text].
  final breaks = lineBreak.allMatches(text).toList();
  var at = 0;
  for (var i = 0; i <= breaks.length; i++) {
    final end = i < breaks.length ? breaks[i].start : text.length;
    final line = text.substring(at, end);
    final trimmed = line.trim();
    if ((trimmed.startsWith('{') && trimmed.endsWith('}')) ||
        sectionHeading(line) != null) {
      add(at, end, SheetRunKind.label);
    } else if (isChordLine(line)) {
      add(at, end, SheetRunKind.chordLine);
    } else {
      var from = at;
      for (final m in RegExp(r'\[([^\]\n]*)\]').allMatches(line)) {
        add(from, at + m.start, SheetRunKind.words);
        add(at + m.start, at + m.start + 1, SheetRunKind.bracket);
        add(at + m.start + 1, at + m.end - 1, SheetRunKind.chord);
        add(at + m.end - 1, at + m.end, SheetRunKind.bracket);
        from = at + m.end;
      }
      add(from, end, SheetRunKind.words);
    }
    // The line break.
    if (i < breaks.length) {
      add(end, breaks[i].end, SheetRunKind.words);
      at = breaks[i].end;
    }
  }
  return runs;
}
