// Reading song text as people paste it. Internal: not exported.

/// Every way apps end a line: `\n`; Windows `\r\n`; old Mac `\r`; the
/// Unicode line and paragraph separators (U+2028, U+2029) that some apps and
/// websites put in copied text; Word's soft line break `\v`; form feed; and
/// NEL (U+0085). Flutter draws all of them as a new line, so the song must
/// be read with all of them as one too.
final lineBreak = RegExp('\r\n|[\n\r\u000B\u000C\u0085\u2028\u2029]');

/// [text] split into lines at any [lineBreak].
List<String> songLines(String text) => text.split(lineBreak);

/// Zero-width characters that text copied from websites can carry next to
/// chords: zero-width space, non-joiner and joiner, word joiner, and the
/// byte order mark.
final _invisible = RegExp('[\u200B\u200C\u200D\u2060\uFEFF]');

/// [token] from a chord line without zero-width characters, so "C" followed
/// by an invisible zero-width space still reads as a chord. Only for chord
/// lines: in words, zero-width joiners matter (Malayalam, Hindi, emoji).
String withoutInvisibles(String token) => token.replaceAll(_invisible, '');
