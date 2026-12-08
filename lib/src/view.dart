import 'package:material_ui/material_ui.dart';

import 'chords.dart';
import 'material_compat.dart';
import 'pinch_zoom.dart';
import 'song_info.dart';
import 'style.dart';

/// A song shown as a chord sheet: chords over the words, section labels as
/// headings. Both ways of writing chords work, mixed too: chords typed on
/// the line above the words (lined up with spaces, as in a notes app) and
/// chords in [brackets].
///
/// Chords typed above the words stay over the letter they were typed over.
/// A line wider than the screen goes on below, broken before a word, and
/// its chords go with their words.
///
/// The view is as tall as the song: put it in a scroll view. Pinch with two
/// fingers to zoom (see [pinchToZoom]).
///
/// ```dart
/// SingleChildScrollView(
///   padding: const EdgeInsets.all(16),
///   child: ChordSheetView(
///     song: 'G        C\nAmazing grace',
///     transpose: 2,
///     onChordTap: (chord) => print(chord), // "A", "D"
///   ),
/// )
/// ```
class ChordSheetView extends StatefulWidget {
  /// The song text.
  final String song;

  /// Semitones up (or down, if negative) to transpose the chords.
  final int transpose;

  /// The key the song is written in, to spell transposed chords with sharps
  /// or flats as that key does (Bb, not A#, in F). Null: the song's
  /// `{key:}`, or else guessed from its first chord.
  final String? songKey;

  /// Text size. With [pinchToZoom], the starting size: the view keeps its
  /// own size from then on, and tells [onFontSizeChanged].
  final double fontSize;
  final double minFontSize;
  final double maxFontSize;

  /// Two fingers moving apart or together change the text size. One-finger
  /// scrolling and taps work as usual.
  final bool pinchToZoom;
  final ValueChanged<double>? onFontSizeChanged;

  /// False: the words only, as for singers. Chords are left out, and so are
  /// lines of only chords.
  final bool showChords;

  /// A chord was tapped: as shown (transposed).
  final ValueChanged<String>? onChordTap;

  /// A chord to light up, like the one being played: the [ChordPosition] of
  /// it among the song's chords.
  final ChordPosition? highlight;

  final ChordSheetStyle style;

  const ChordSheetView({
    super.key,
    required this.song,
    this.transpose = 0,
    this.songKey,
    this.fontSize = 18,
    this.minFontSize = 12,
    this.maxFontSize = 40,
    this.pinchToZoom = true,
    this.onFontSizeChanged,
    this.showChords = true,
    this.onChordTap,
    this.highlight,
    this.style = const ChordSheetStyle(),
  });

  @override
  State<ChordSheetView> createState() => _ChordSheetViewState();
}

/// Where a chord is in a song as [parseChordPro] reads it: its [line], and
/// which of that line's chords it is ([chord], counting chords only, not
/// bar lines or repeat marks).
typedef ChordPosition = ({int line, int chord});

class _ChordSheetViewState extends State<ChordSheetView> {
  late double _fontSize = widget.fontSize;
  double _zoomFrom = 0;

  @override
  void didUpdateWidget(ChordSheetView old) {
    super.didUpdateWidget(old);
    if (widget.fontSize != old.fontSize) _fontSize = widget.fontSize;
  }

  /// Text sizes go in half-point steps, so fingers trembling on the screen
  /// don't lay the song out again every frame.
  void _zoom(double size) {
    final next = ((size * 2).round() / 2).clamp(
      widget.minFontSize,
      widget.maxFontSize,
    );
    if (next == _fontSize) return;
    setState(() => _fontSize = next);
    widget.onFontSizeChanged?.call(next);
  }

  // The song as read, kept while it doesn't change: zooming rebuilds every
  // frame and needn't read the song (or guess its key) again.
  String? _readSong;
  late List<SongLine> _allLines;
  late String _readKey;

  void _read() {
    if (_readSong == widget.song) return;
    _readSong = widget.song;
    _allLines = parseChordPro(widget.song);
    _readKey = SongInfo.of(widget.song).key ?? detectKey(widget.song);
  }

  @override
  Widget build(BuildContext context) {
    _read();
    final all = _allLines;
    final lines = widget.showChords ? all : lyricsOnly(all);
    final key = widget.songKey ?? _readKey;
    final look = SheetLook.of(
      context,
      widget.style,
      fontSize: _fontSize,
      transpose: widget.transpose,
      spelling: spellingForKey(transposeKey(key, widget.transpose)),
      asTyped: lines.any((l) => l.type == LineType.chordsOver),
      onChordTap: widget.onChordTap,
    );
    final highlight = widget.showChords ? widget.highlight : null;
    final sheet = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, line) in lines.indexed)
          ChordSheetLine.styled(
            line,
            look,
            highlight: highlight?.line == i ? highlight!.chord : null,
          ),
      ],
    );
    if (!widget.pinchToZoom) return sheet;
    return PinchZoom(
      onStart: () => _zoomFrom = _fontSize,
      onScale: (scale) => _zoom(_zoomFrom * scale),
      child: sheet,
    );
  }
}

/// The song as words only: chords dropped, lines of only chords (intro,
/// instrumental) left out, without leaving doubled blank lines behind.
List<SongLine> lyricsOnly(List<SongLine> lines) {
  final out = <SongLine>[];
  for (final l in lines) {
    final SongLine kept;
    switch (l.type) {
      case LineType.chordsOver:
        if (l.lyric.trim().isEmpty) continue;
        kept = SongLine.lyric([ChordSegment('', l.lyric)]);
      case LineType.lyric:
        kept = SongLine.lyric([
          ChordSegment('', l.segments.map((s) => s.text).join()),
        ]);
      case LineType.empty:
        if (out.isEmpty || out.last.type == LineType.empty) continue;
        kept = l;
      case LineType.label:
        kept = l;
    }
    out.add(kept);
  }
  return out;
}

/// How lines are drawn: at a size, transposed, in fonts and colours.
class SheetLook {
  final double fontSize;
  final int transpose;
  final Spelling spelling;
  final TextStyle chord;
  final TextStyle lyric;

  /// Chord lines typed above the words: the font and size of [lyric] there.
  final TextStyle chordAbove;

  /// The original chord in small grey text, when transposed.
  final TextStyle original;
  final bool showOriginal;
  final TextStyle label;
  final Color labelBackground;
  final Color highlight;
  final Color highlightBorder;
  final ValueChanged<String>? onChordTap;

  const SheetLook({
    required this.fontSize,
    required this.transpose,
    required this.spelling,
    required this.chord,
    required this.lyric,
    required this.chordAbove,
    required this.original,
    required this.showOriginal,
    required this.label,
    required this.labelBackground,
    required this.highlight,
    required this.highlightBorder,
    this.onChordTap,
  });

  /// [style] at [fontSize], with the theme for what it leaves out.
  /// [asTyped]: the song has chords typed above the words, so all its words
  /// are in the font those were lined up in.
  factory SheetLook.of(
    BuildContext context,
    ChordSheetStyle style, {
    required double fontSize,
    int transpose = 0,
    Spelling spelling = Spelling.either,
    required bool asTyped,
    ValueChanged<String>? onChordTap,
  }) {
    final theme = sheetThemeOf(context);
    final scheme = theme.colorScheme;
    final chordColor = style.chordColor ?? scheme.secondary;
    final lyricFamily = asTyped
        ? style.typedFontFamily
        : style.lyricFontFamily ?? theme.textTheme.bodyLarge?.fontFamily;
    final lyric = TextStyle(
      fontFamily: lyricFamily,
      fontWeight: FontWeight.w400,
      fontSize: fontSize,
      height: 1.35,
      letterSpacing: 0,
      color: style.lyricColor ?? scheme.onSurface,
    );
    final chord = TextStyle(
      fontFamily: style.chordFontFamily ?? lyricFamily,
      fontSize: fontSize * 0.82,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
      color: chordColor,
      height: 1.15,
    );
    return SheetLook(
      fontSize: fontSize,
      transpose: transpose,
      spelling: spelling,
      onChordTap: onChordTap,
      lyric: lyric,
      chord: chord,
      chordAbove: TextStyle(
        fontFamily: style.typedFontFamily,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: chordColor,
        height: 1.25,
      ),
      original: chord.copyWith(
        fontSize: fontSize * 0.58,
        fontWeight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
      showOriginal: style.showOriginalChord,
      label: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 12,
        letterSpacing: 1.2,
        color: style.labelColor ?? scheme.onPrimaryContainer,
      ),
      labelBackground: style.labelBackground ?? scheme.primaryContainer,
      highlight: style.highlightColor ?? scheme.secondaryContainer,
      highlightBorder: chordColor,
    );
  }

  bool get transposed => transpose % 12 != 0;

  String shown(String chord) =>
      transposeChord(chord, transpose, spelling: spelling);
}

/// One line of a song as [ChordSheetView] draws it: words with chords over
/// them, a section label, or a blank line. For laying a song out yourself.
class ChordSheetLine extends StatelessWidget {
  final SongLine line;
  final SheetLook? _look;
  final double fontSize;
  final bool asTyped;
  final ChordSheetStyle style;
  final ValueChanged<String>? onChordTap;

  /// Which of the line's chords to light up (counting chords only).
  final int? highlight;

  /// [asTyped]: the song has chords typed above the words anywhere, so its
  /// words are drawn in [ChordSheetStyle.typedFontFamily] (as the whole
  /// song should be, to look the same line to line).
  const ChordSheetLine(
    this.line, {
    super.key,
    this.fontSize = 18,
    required this.asTyped,
    this.style = const ChordSheetStyle(),
    this.onChordTap,
    this.highlight,
  }) : _look = null;

  /// With a [SheetLook] already worked out (for many lines). Its size and
  /// chord taps are the look's; [asTyped] and [style] aren't used.
  ChordSheetLine.styled(this.line, SheetLook look, {super.key, this.highlight})
    : _look = look,
      fontSize = look.fontSize,
      asTyped = false,
      style = const ChordSheetStyle(),
      onChordTap = look.onChordTap;

  @override
  Widget build(BuildContext context) {
    final look =
        _look ??
        SheetLook.of(
          context,
          style,
          fontSize: fontSize,
          asTyped: asTyped,
          onChordTap: onChordTap,
        );
    switch (line.type) {
      case LineType.empty:
        return SizedBox(height: look.fontSize * 0.9);
      case LineType.chordsOver:
        return _ChordsOverWords(line, look, highlight: highlight);
      case LineType.label:
        return Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: look.labelBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(line.label.toUpperCase(), style: look.label),
            ),
          ),
        );
      case LineType.lyric when !line.hasChords:
        // Words only: wrap like normal text.
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            line.segments.map((s) => s.text).join(),
            style: look.lyric,
          ),
        );
      case LineType.lyric:
        var chordsSoFar = 0;
        return Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              for (final seg in line.segments)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _chordLabel(
                      look,
                      seg.chord,
                      lit: seg.chord.isNotEmpty && highlight == chordsSoFar++,
                    ),
                    // Non-breaking spaces so trailing spaces keep their width.
                    Text(seg.text.replaceAll(' ', ' '), style: look.lyric),
                  ],
                ),
            ],
          ),
        );
    }
  }

  /// The chord, followed by the original in small grey text when
  /// transposed: "A (G)".
  static Widget _chordLabel(SheetLook look, String chord, {bool lit = false}) {
    if (chord.isEmpty) return Text(' ', style: look.chord);
    final shown = look.shown(chord);
    return _TappableChord(
      onTap: look.onChordTap == null ? null : () => look.onChordTap!(shown),
      lit: lit ? look : null,
      child: !look.transposed || !look.showOriginal
          ? Text('$shown ', style: look.chord)
          : Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: shown, style: look.chord),
                  TextSpan(text: ' ($chord) ', style: look.original),
                ],
              ),
            ),
    );
  }
}

/// A chord line typed above the words, shown as typed.
///
/// People line chords up with spaces in a notes app, in a proportional font.
/// So both lines are laid out in that kind of font and each chord is drawn
/// where its first letter falls in the chord line as typed: over the same
/// letter of the words as in the notes app. When transposed, a chord that
/// got longer (G -> G#) pushes the next one along only if they would touch.
/// A line wider than the screen continues below, broken before a word (or a
/// chord past the end of the words), and chords go with their words.
class _ChordsOverWords extends StatelessWidget {
  final SongLine line;
  final SheetLook look;
  final int? highlight;
  const _ChordsOverWords(this.line, this.look, {this.highlight});

  String _label(ChordMark m) => m.isChord ? look.shown(m.text) : m.text;

  /// The chord line as typed, rebuilt from its marks.
  String _typedChordLine() {
    final out = StringBuffer();
    for (final m in line.marks) {
      out
        ..write(' ' * (m.column - out.length).clamp(0, 1 << 20))
        ..write(m.text);
    }
    return out.toString();
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final words = line.lyric;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final painters = <TextPainter>[];
        TextPainter measure(String text, TextStyle s) {
          final p = TextPainter(
            text: TextSpan(text: text, style: s),
            textDirection: direction,
            textScaler: scaler,
            maxLines: 1,
          )..layout();
          painters.add(p);
          return p;
        }

        double caretX(TextPainter p, int offset) =>
            p.getOffsetForCaret(TextPosition(offset: offset), Rect.zero).dx;

        // Where each chord was typed: measured in the words' font, as spaces
        // and letters were sized when the chords were lined up.
        final typed = measure(_typedChordLine(), look.lyric);
        var chordsSoFar = 0;
        final chords = [
          for (final m in line.marks)
            (
              x: caretX(typed, m.column),
              isChord: m.isChord,
              lit: m.isChord && highlight == chordsSoFar++,
              label: _label(m),
              width: measure(_label(m), look.chordAbove).width,
            ),
        ];
        final gap = measure(' ', look.chordAbove).width;
        // A chord typed a little before a word (in the space before it) is
        // meant for that word, so it goes with it when the line breaks.
        final slack = 1.5 * measure(' ', look.lyric).width;
        bool inRow(double x, double from, double to) =>
            x >= from - slack && x < to - slack;
        final chordHeight = measure('Ag', look.chordAbove).height;
        final lyric = measure(words, look.lyric);
        final wordsEnd = lyric.width;

        // Places a row can start at: the start of a word, or a chord past
        // the end of the words.
        final starts = <double>{
          for (var i = 1; i < words.length; i++)
            if (words[i - 1] == ' ' && words[i] != ' ') caretX(lyric, i),
          for (final c in chords)
            if (c.x >= wordsEnd) c.x,
        }.toList()..sort();

        // Whether everything from [from] up to [to] fits on one row.
        bool fits(double from, double to) {
          if (to.clamp(0, wordsEnd) - from > maxWidth) return false;
          return chords.every(
            (c) =>
                !inRow(c.x, from, to) ||
                (c.x - from).clamp(0, double.infinity) + c.width <= maxWidth,
          );
        }

        // Split into rows.
        final rowStarts = <double>[0];
        while (true) {
          final from = rowStarts.last;
          if (fits(from, double.infinity)) break;
          final later = starts.where((x) => x > from + 0.5);
          if (later.isEmpty) break; // one long word: let it run off
          rowStarts.add(
            later.lastWhere((x) => fits(from, x), orElse: () => later.first),
          );
        }

        int wordIndexAt(double x) => x >= wordsEnd
            ? words.length
            : lyric.getPositionForOffset(Offset(x, 0)).offset;

        final rows = <Widget>[];
        for (var r = 0; r < rowStarts.length; r++) {
          final from = rowStarts[r];
          final to = r + 1 < rowStarts.length
              ? rowStarts[r + 1]
              : double.infinity;
          // Chords over this row, nudged right only if one would touch the last.
          final placed = <Widget>[];
          var end = double.negativeInfinity;
          for (final c in chords) {
            if (!inRow(c.x, from, to)) continue;
            final x = (c.x - from).clamp(0.0, double.infinity);
            final left = x < end + gap ? end + gap : x;
            final text = Text(c.label, style: look.chordAbove, softWrap: false);
            placed.add(
              Positioned(
                left: left,
                child: c.isChord
                    ? _TappableChord(
                        onTap: look.onChordTap == null
                            ? null
                            : () => look.onChordTap!(c.label),
                        lit: c.lit ? look : null,
                        child: text,
                      )
                    : text,
              ),
            );
            end = left + c.width;
          }
          if (placed.isNotEmpty) {
            rows.add(
              SizedBox(
                width: maxWidth,
                height: chordHeight,
                child: Stack(clipBehavior: Clip.none, children: placed),
              ),
            );
          }
          final piece = words
              .substring(wordIndexAt(from), wordIndexAt(to))
              .trimRight();
          if (piece.trim().isNotEmpty) {
            rows.add(Text(piece, style: look.lyric, softWrap: false));
          }
        }
        for (final p in painters) {
          p.dispose();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          ),
        );
      },
    );
  }
}

/// A chord, tappable when there is something to do on a tap, and lit up
/// (with [lit]'s colours) when highlighted.
class _TappableChord extends StatelessWidget {
  final VoidCallback? onTap;
  final SheetLook? lit;
  final Widget child;
  const _TappableChord({required this.onTap, required this.child, this.lit});

  @override
  Widget build(BuildContext context) {
    final look = lit;
    final shown = look == null
        ? child
        // Lit behind the letters, a little wider than them, without moving
        // anything.
        : Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: -4,
                right: -2,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  key: const ValueKey('highlight'),
                  decoration: BoxDecoration(
                    color: look.highlight,
                    border: Border.all(color: look.highlightBorder, width: 1.5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              child,
            ],
          );
    if (onTap == null) return Semantics(selected: lit != null, child: shown);
    return Semantics(
      button: true,
      selected: lit != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: shown,
      ),
    );
  }
}
