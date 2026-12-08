import 'song_text.dart';

/// What a song says about itself in ChordPro directives, each on a line of
/// its own: `{title: Amazing Grace}`, `{artist: John Newton}`, `{key: G}`,
/// `{capo: 2}`, `{tempo: 90}`, `{time: 3/4}`. Short forms (`{t:}`, `{st:}`)
/// work too. Directives aren't shown as words by the song views.
class SongInfo {
  final String? title;

  /// `{artist:}`, or `{subtitle:}` / `{st:}` as many songbooks use it.
  final String? artist;
  final String? key;
  final int? capo;

  /// Beats a minute.
  final int? tempo;

  /// Time signature, like "3/4".
  final String? time;

  /// Every directive with a value, by name as written (lower case), last
  /// one winning: also ones this class has no field for, like `album`.
  final Map<String, String> all;

  const SongInfo({
    this.title,
    this.artist,
    this.key,
    this.capo,
    this.tempo,
    this.time,
    this.all = const {},
  });

  /// Reads the directives of [content].
  factory SongInfo.of(String content) {
    final all = <String, String>{};
    for (final line in songLines(content)) {
      final m = _directive.firstMatch(line);
      if (m == null) continue;
      final value = m.group(2)!.trim();
      if (value.isNotEmpty) all[m.group(1)!.toLowerCase()] = value;
    }
    String? first(List<String> names) {
      for (final n in names) {
        if (all[n] case final v?) return v;
      }
      return null;
    }

    final time = first(['time']);
    return SongInfo(
      title: first(['title', 't']),
      artist: first(['artist', 'subtitle', 'st']),
      key: first(['key']),
      capo: int.tryParse(first(['capo']) ?? ''),
      tempo: int.tryParse(first(['tempo']) ?? ''),
      time: time?.replaceAll(' ', ''),
      all: Map.unmodifiable(all),
    );
  }
}

/// `{name: value}` on a line of its own.
final _directive = RegExp(r'^\s*\{\s*([A-Za-z_]+)\s*:([^}]*)\}\s*$');
