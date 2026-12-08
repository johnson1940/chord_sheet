import 'package:material_ui/material_ui.dart';

/// How songs look: fonts and colours. Anything left null comes from the
/// app's [Theme].
@immutable
class ChordSheetStyle {
  /// The font chords typed above the words were lined up in. Both lines are
  /// drawn in it, so each chord stays over the letter it was typed over.
  ///
  /// Most people line chords up in a phone's notes app, in the phone's own
  /// font; null (the default) uses the platform's font, which is that one
  /// (Roboto on Android, San Francisco on iOS). Give the family your app
  /// bundles if songs come from somewhere else.
  final String? typedFontFamily;

  /// The font of the words in songs that only have chords in [brackets].
  /// Null: the theme's body text font.
  final String? lyricFontFamily;

  /// The font of chords in [brackets], drawn over their words. Null: the
  /// words' font.
  final String? chordFontFamily;

  /// Chords. Null: [ColorScheme.secondary].
  final Color? chordColor;

  /// Words. Null: [ColorScheme.onSurface].
  final Color? lyricColor;

  /// Section labels ({c: Chorus}). Null: [ColorScheme.onPrimaryContainer] on
  /// [ColorScheme.primaryContainer].
  final Color? labelColor;
  final Color? labelBackground;

  /// Behind a highlighted chord (see [ChordSheetView.highlight]). Null:
  /// [ColorScheme.secondaryContainer].
  final Color? highlightColor;

  /// The chord as written, in small grey text after a transposed one:
  /// "A (G)". On by default.
  final bool showOriginalChord;

  const ChordSheetStyle({
    this.typedFontFamily,
    this.lyricFontFamily,
    this.chordFontFamily,
    this.chordColor,
    this.lyricColor,
    this.labelColor,
    this.labelBackground,
    this.highlightColor,
    this.showOriginalChord = true,
  });

  ChordSheetStyle copyWith({
    String? typedFontFamily,
    String? lyricFontFamily,
    String? chordFontFamily,
    Color? chordColor,
    Color? lyricColor,
    Color? labelColor,
    Color? labelBackground,
    Color? highlightColor,
    bool? showOriginalChord,
  }) => ChordSheetStyle(
    typedFontFamily: typedFontFamily ?? this.typedFontFamily,
    lyricFontFamily: lyricFontFamily ?? this.lyricFontFamily,
    chordFontFamily: chordFontFamily ?? this.chordFontFamily,
    chordColor: chordColor ?? this.chordColor,
    lyricColor: lyricColor ?? this.lyricColor,
    labelColor: labelColor ?? this.labelColor,
    labelBackground: labelBackground ?? this.labelBackground,
    highlightColor: highlightColor ?? this.highlightColor,
    showOriginalChord: showOriginalChord ?? this.showOriginalChord,
  );
}
