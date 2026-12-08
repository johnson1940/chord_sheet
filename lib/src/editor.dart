import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'chord_text_controller.dart';
import 'chords.dart';
import 'material_compat.dart';
import 'pinch_zoom.dart';
import 'song_text.dart';
import 'style.dart';
import 'view.dart';

/// A song edited on the chord sheet itself: it looks as [ChordSheetView]
/// shows it (chords over the words, section labels as headings), and
/// tapping a line opens it, as typed (its chord line and words together),
/// in a box right there. Changes go into [controller] as they are typed.
/// Pinch with two fingers to zoom.
///
/// Only the lines changed are rewritten, exactly as typed: spaces, and so
/// where chords sit over the words, are kept.
///
/// The editor is as tall as the song: put it in a scroll view.
///
/// ```dart
/// final song = TextEditingController(text: 'G        C\nAmazing grace');
/// ...
/// SingleChildScrollView(child: ChordSheetEditor(controller: song))
/// ```
class ChordSheetEditor extends StatefulWidget {
  final TextEditingController controller;
  final ChordSheetStyle style;

  /// The starting text size; pinching changes it.
  final double fontSize;
  final double minFontSize;
  final double maxFontSize;

  /// Shown above the song. Null for none.
  final String? hint;

  /// Everything else the editor says, to translate it.
  final ChordSheetEditorTexts texts;

  const ChordSheetEditor({
    super.key,
    required this.controller,
    this.style = const ChordSheetStyle(),
    this.fontSize = 18,
    this.minFontSize = 12,
    this.maxFontSize = 40,
    this.hint = 'Tap a line to change it. Pinch with two fingers to zoom.',
    this.texts = const ChordSheetEditorTexts(),
  });

  @override
  State<ChordSheetEditor> createState() => _ChordSheetEditorState();
}

/// What [ChordSheetEditor] says, in English unless given. Pass your own to
/// translate it:
///
/// ```dart
/// ChordSheetEditor(
///   controller: song,
///   hint: 'Toca una línea para cambiarla.',
///   texts: const ChordSheetEditorTexts(
///     done: 'Listo',
///     lineBelow: 'Línea abajo',
///     deleteLine: 'Borrar esta línea',
///     lineDeleted: 'Línea borrada',
///     undo: 'Deshacer',
///     addLine: 'Añadir una línea',
///     boxHint: 'Letra, con acordes arriba o entre [ ]',
///     startTyping: 'Toca aquí para escribir la letra y los acordes.',
///   ),
/// )
/// ```
@immutable
class ChordSheetEditorTexts {
  /// The button that closes the line being changed.
  final String done;

  /// The button that adds a line below the one being changed.
  final String lineBelow;

  /// The tooltip of the button that deletes the line being changed.
  final String deleteLine;

  /// The message once a line is deleted, and its button to bring it back.
  final String lineDeleted;
  final String undo;

  /// The button under the song that adds a line at the end.
  final String addLine;

  /// Shown in the box while the line being changed is empty.
  final String boxHint;

  /// Shown when the song is empty: where to start, with an example.
  final String startTyping;

  const ChordSheetEditorTexts({
    this.done = 'Done',
    this.lineBelow = 'Line below',
    this.deleteLine = 'Delete this line',
    this.lineDeleted = 'Line deleted',
    this.undo = 'Undo',
    this.addLine = 'Add a line',
    this.boxHint = 'Words, with chords above or in [ ]',
    this.startTyping =
        'Tap here to type the words and chords.\n\n'
        '{c: Verse 1}\n'
        'G              C                  G\n'
        'Amazing grace, how sweet the sound\n\n'
        'Chords on the line above the words,\n'
        'or in [brackets]: [G]Amazing [C]grace',
  });
}

/// Lines [start] to [start] + [count] of the song text, shown as one: a chord
/// line with its words, or a single line.
typedef _Group = ({int start, int count});

class _ChordSheetEditorState extends State<ChordSheetEditor> {
  TextEditingController get _text => widget.controller;

  late double _fontSize = widget.fontSize;

  /// The lines open in the box, if any.
  int? _start;
  int _count = 0;

  final _box = ChordTextController();
  final _boxFocus = FocusNode();
  bool _writing = false;

  /// Text size as a pinch started.
  double _sizeFrom = 18;

  @override
  void initState() {
    super.initState();
    _text.addListener(_textChanged);
    _box.addListener(_boxChanged);
  }

  @override
  void dispose() {
    _text.removeListener(_textChanged);
    _box.dispose();
    _boxFocus.dispose();
    super.dispose();
  }

  List<String> get _lines => songLines(_text.text);

  void _textChanged() {
    if (!_writing) setState(() {});
  }

  /// Puts what's typed in the box in place of the lines it holds.
  void _boxChanged() {
    final start = _start;
    if (start == null) return;
    final lines = _lines;
    final typed = songLines(_box.text);
    final end = math.min(start + _count, lines.length);
    lines.replaceRange(start, end, typed);
    _count = typed.length;
    _setText(lines.join('\n'));
  }

  void _setText(String text) {
    if (text == _text.text) return;
    _writing = true;
    _text.text = text;
    _writing = false;
    setState(() {});
  }

  void _open(int start, int count) {
    final lines = _lines;
    setState(() {
      _start = start;
      _count = count;
    });
    final text = lines.sublist(start, start + count).join('\n');
    // The cursor at the end of the words (the last line).
    _box.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _boxFocus.requestFocus();
    });
  }

  void _close() {
    setState(() => _start = null);
    _boxFocus.unfocus();
  }

  void _addLineBelow() {
    final at = _start! + _count;
    final lines = _lines..insert(at, '');
    _setText(lines.join('\n'));
    _open(at, 1);
  }

  void _addLineAtEnd() {
    if (_text.text.isEmpty) return _open(0, 1);
    final lines = _lines..add('');
    _setText(lines.join('\n'));
    _open(lines.length - 1, 1);
  }

  void _delete() {
    final before = _text.text;
    final lines = _lines..removeRange(_start!, _start! + _count);
    _close();
    _setText(lines.join('\n'));
    showSheetSnackBar(
      context,
      message: widget.texts.lineDeleted,
      actionLabel: widget.texts.undo,
      onAction: () => _setText(before),
    );
  }

  /// In half-point steps, as in the view.
  void _zoom(double size) {
    final next = ((size * 2).round() / 2).clamp(
      widget.minFontSize,
      widget.maxFontSize,
    );
    if (next != _fontSize) setState(() => _fontSize = next);
  }

  /// Lines [from] to [to] as they are shown: a chord line with the words
  /// under it together, any other line alone.
  static List<_Group> _groups(List<String> lines, int from, int to) {
    final groups = <_Group>[];
    for (var i = from; i < to; i++) {
      final pair =
          isChordLine(lines[i]) &&
          i + 1 < to &&
          isWordsUnderChords(lines[i + 1]);
      groups.add((start: i, count: pair ? 2 : 1));
      if (pair) i++;
    }
    return groups;
  }

  // Built inside MaterialCompat, so its text fields and buttons work in apps
  // on flutter/material.dart too.
  @override
  Widget build(BuildContext context) =>
      MaterialCompat(child: Builder(builder: _build));

  Widget _build(BuildContext context) {
    final theme = sheetThemeOf(context);
    final scheme = theme.colorScheme;
    final empty = _text.text.isEmpty && _start == null;
    final lines = _lines;
    final start = _start;
    // As the song screen decides it: chords typed above the words anywhere
    // put all the words in the font they were lined up in.
    final asTyped = parseChordPro(_text.text)
        .any((l) => l.type == LineType.chordsOver);

    Widget group(_Group g) {
      final text = lines.sublist(g.start, g.start + g.count).join('\n');
      final shown = parseChordPro(text);
      void open() => _open(g.start, g.count);
      return InkWell(
        key: ValueKey('line ${g.start}'),
        onTap: open,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: shown.isEmpty
              // Not shown on the song screen (like {title: ...}): shown
              // faintly here, so it can still be changed.
              ? Text(
                  text,
                  style: TextStyle(
                    fontSize: _fontSize * 0.75,
                    color: scheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final l in shown)
                      ChordSheetLine(
                        l,
                        fontSize: _fontSize,
                        asTyped: asTyped,
                        style: widget.style,
                        onChordTap: (_) => open(),
                      ),
                  ],
                ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.hint case final hint?)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              hint,
              style: theme.textTheme.bodySmall!.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        PinchZoom(
          onStart: () => _sizeFrom = _fontSize,
          onScale: (scale) => _zoom(_sizeFrom * scale),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            decoration: BoxDecoration(
              color: theme.inputDecorationTheme.fillColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: empty
                ? _StartTyping(
                    text: widget.texts.startTyping,
                    onTap: _addLineAtEnd,
                    fontFamily: widget.style.typedFontFamily,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (start == null)
                        for (final g in _groups(lines, 0, lines.length))
                          group(g)
                      else ...[
                        for (final g in _groups(lines, 0, start)) group(g),
                        _LineBox(
                          controller: _box,
                          focusNode: _boxFocus,
                          fontSize: _fontSize,
                          fontFamily: widget.style.typedFontFamily,
                          onAddBelow: _addLineBelow,
                          onDelete: _delete,
                          onDone: _close,
                          texts: widget.texts,
                        ),
                        for (final g in _groups(
                          lines,
                          math.min(start + _count, lines.length),
                          lines.length,
                        ))
                          group(g),
                      ],
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _addLineAtEnd,
                          icon: const Icon(Icons.add_rounded),
                          label: Text(widget.texts.addLine),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// An empty song: where to start typing.
class _StartTyping extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final String? fontFamily;
  const _StartTyping({
    required this.text,
    required this.onTap,
    this.fontFamily,
  });

  @override
  Widget build(BuildContext context) {
    final theme = sheetThemeOf(context);
    final faint = theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            height: 1.45,
            color: faint,
          ),
        ),
      ),
    );
  }
}

/// The line being changed, as typed: the chord line above the words (or
/// the words with [chords]). Lines don't wrap, so chords stay over their
/// words; long ones scroll sideways.
class _LineBox extends StatefulWidget {
  final ChordTextController controller;
  final FocusNode focusNode;
  final double fontSize;
  final String? fontFamily;
  final VoidCallback onAddBelow;
  final VoidCallback onDelete;
  final VoidCallback onDone;
  final ChordSheetEditorTexts texts;

  const _LineBox({
    required this.controller,
    required this.focusNode,
    required this.fontSize,
    this.fontFamily,
    required this.onAddBelow,
    required this.onDelete,
    required this.onDone,
    required this.texts,
  });

  @override
  State<_LineBox> createState() => _LineBoxState();
}

class _LineBoxState extends State<_LineBox> {
  final _sideways = ScrollController();

  @override
  void dispose() {
    _sideways.dispose();
    super.dispose();
  }

  /// The font the chords were lined up in, with no letter spacing from the
  /// theme (the song screen has none either).
  TextStyle get _style => TextStyle(
    fontFamily: widget.fontFamily,
    fontSize: widget.fontSize,
    height: 1.4,
    letterSpacing: 0,
  );

  /// Width of the longest line as the text field draws it.
  double _longest(BuildContext context) {
    final painter = TextPainter(
      text: widget.controller.buildTextSpan(
        context: context,
        style: sheetThemeOf(context).textTheme.bodyLarge!.merge(_style),
        withComposing: false,
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = sheetThemeOf(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.primary, width: 1.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) => ValueListenableBuilder(
              valueListenable: widget.controller,
              builder: (context, _, _) {
                const pad = 10.0;
                final width = math.max(
                  box.maxWidth - 2 * pad,
                  _longest(context) + 24,
                );
                return Scrollbar(
                  controller: _sideways,
                  child: SingleChildScrollView(
                    controller: _sideways,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(pad),
                    child: SizedBox(
                      width: width,
                      child: TextField(
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        // Don't let the keyboard change chord names (Bb, Dm)
                        // or the spaces that line chords up.
                        autocorrect: false,
                        smartDashesType: SmartDashesType.disabled,
                        smartQuotesType: SmartQuotesType.disabled,
                        style: _style,
                        decoration: InputDecoration(
                          isCollapsed: true,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: widget.texts.boxHint,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 6, 4),
            child: Row(
              children: [
                // Big text on a narrow phone: the label gives way.
                Flexible(
                  child: TextButton.icon(
                    onPressed: widget.onAddBelow,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(
                      widget.texts.lineBelow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: widget.texts.deleteLine,
                  onPressed: widget.onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: widget.onDone,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(widget.texts.done),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
