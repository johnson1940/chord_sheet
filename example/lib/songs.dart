import 'package:chord_sheet/chord_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// A song in the library: its text, and the settings the reader last used
/// for it (saved through `onFontSizeChanged` and the transpose buttons).
class Song {
  final String id;
  final String text;
  final int transpose;
  final double fontSize;

  const Song(this.id, this.text, {this.transpose = 0, this.fontSize = 18});

  SongInfo get info => SongInfo.of(text);

  /// The `{title:}`, or the first line of words.
  String get title =>
      info.title ??
      plainLyrics(text).split('\n').firstOrNull?.trim() ??
      'Untitled';

  /// The `{key:}` the song gives, else the key [detectKey] guesses.
  String get key => info.key ?? detectKey(text);
  bool get keyIsGuessed => info.key == null;

  Song copyWith({String? text, int? transpose, double? fontSize}) => Song(
    id,
    text ?? this.text,
    transpose: transpose ?? this.transpose,
    fontSize: fontSize ?? this.fontSize,
  );
}

/// The songs, kept in memory. A real app would save them to disk.
class SongLibrary extends ChangeNotifier {
  final List<Song> _songs;
  var _nextId = 0;

  SongLibrary(List<String> texts)
    : _songs = [for (final (i, t) in texts.indexed) Song('$i', t)] {
    _nextId = texts.length;
  }

  factory SongLibrary.withSamples() => SongLibrary(sampleSongs);

  List<Song> get songs => List.unmodifiable(_songs);

  Song? byId(String id) => _songs.where((s) => s.id == id).firstOrNull;

  /// Songs whose title, artist or words contain [query]. The words come
  /// from [plainLyrics], so "am" finds "amazing" but not every song with an
  /// Am chord.
  List<Song> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return songs;
    return [
      for (final s in _songs)
        if ([
          s.title,
          s.info.artist ?? '',
          plainLyrics(s.text),
        ].any((t) => t.toLowerCase().contains(q)))
          s,
    ];
  }

  String add(String text) {
    final id = '${_nextId++}';
    _songs.insert(0, Song(id, text));
    notifyListeners();
    return id;
  }

  void update(Song song) {
    final i = _songs.indexWhere((s) => s.id == song.id);
    if (i == -1) return;
    _songs[i] = song;
    notifyListeners();
  }

  void remove(String id) {
    _songs.removeWhere((s) => s.id == id);
    notifyListeners();
  }
}

/// Songs that between them use every way of writing a song the package
/// reads. Amazing Grace is in the public domain; the others were written
/// for this example.
const sampleSongs = [amazingGrace, morningRoad, harbourLights, winterLantern];

/// Both ways of writing chords mixed in one song, chord-only lines with bar
/// lines and repeats, and every directive SongInfo reads (plus one it has
/// no field for: album).
const amazingGrace = '''{title: Amazing Grace}
{artist: John Newton}
{album: Old Hymns}
{key: G}
{tempo: 72}
{time: 3/4}

{c: Intro}
| G | C | G | D |

{c: Verse 1}
G                 G7          C          G
Amazing grace, how sweet the sound
                              D
That saved a wretch like me
G               G7            C          G
I once was lost, but now am found
                  D            G
Was blind, but now I see

{c: Verse 2}
[G]'Twas grace that [G7]taught my [C]heart to [G]fear
And grace my fears re[D]lieved
[G]How precious [G7]did that [C]grace ap[G]pear
The [Em]hour I [D]first be[G]lieved

{c: Ending}
| G | C | G | D | x2''';

/// Chords typed above the words, as in a notes app, and no {key:}: the key
/// is guessed. The song is in G but opens on Em, which a guess from the
/// first chord alone would get wrong.
const morningRoad = '''{title: Morning Road}
{artist: The Example Band}
{tempo: 96}

{c: Verse}
Em            C
Out on the morning road
G                  D
Dust on my travelling shoes
Em              C
Sun coming up slow
G             D          G
Nothing much left to lose

{c: Chorus}
C          G
Keep on walking
D              Em
Keep on talking
C            D           G
Home is where the road goes''';

/// Only ChordPro [inline] chords, in a flat key: transposed, its chords are
/// spelled with flats (Bb, Eb), not sharps. Uses {sov} and {soc} sections.
const harbourLights = '''{title: Harbour Lights}
{artist: Example Folk Trio}
{key: F}
{capo: 1}
{tempo: 110}
{time: 4/4}

{sov}
[F]Lanterns on the [Bb]water, [F]boats come sailing [C7]in
[Dm]Ropes are thrown and [Bb]tied, the [C7]night is set to be[F]gin
{eov}

{soc}
[Bb]Harbour [C]lights, [F]shine on [Dm]me
[Gm]Guide me [C7]home a[F]cross the [C7/E]sea
{eoc}''';

/// A minor key (guessed: Am, with its major 5th E7), slash chords, sus
/// chords, N.C. (no chord), a line long enough to wrap on a phone, and
/// repeat marks like (x4).
const winterLantern = '''{title: Winter Lantern}
{artist: Example Duo}
{tempo: 60}
{time: 6/8}

{c: Intro}
| Am | F | C | E7 | x2

{c: Verse}
Am                    F
Snow is on the window, the fire is burning low
C                    G/B                Am               E7
Hold the winter lantern up and light the way for us to go, the way for us to go
Am              F           E7      Am
Every road is quiet, every door is closed

{c: Bridge}
F         G          C       Am
Wait for spring to come around
N.C.                       E7
And we listen for the sound
Dm7        E7sus4   E7
Till the morning

{c: Outro}
| Am  F | C  E7 | Am | (x4)''';
