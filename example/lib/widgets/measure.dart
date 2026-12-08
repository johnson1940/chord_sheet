import 'package:chord_sheet/chord_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// The text style songs typed in a notes app were lined up in: the
/// platform's own font (fontFamily null), as [ChordSheetStyle] assumes by
/// default. Pass a family if your songs come from somewhere else.
const typedStyle = TextStyle(fontSize: 18, letterSpacing: 0);

/// A [MeasureText] for [SongSheet.parse] and [chordsOverLyricsToChordPro]:
/// the width of text in [style], so each chord typed above the words is
/// matched to the letter it was typed over.
MeasureText measureIn(TextStyle style) => (String text) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
};
