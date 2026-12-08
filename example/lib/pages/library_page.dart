import 'package:material_ui/material_ui.dart';

import '../songs.dart';
import 'chord_lab_page.dart';
import 'editors.dart';
import 'song_page.dart';

/// The songs, searchable by their words. Each shows its key: from `{key:}`,
/// or guessed by `detectKey` (marked "guessed").
class LibraryPage extends StatefulWidget {
  final SongLibrary library;

  const LibraryPage({super.key, required this.library});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _newSong() async {
    final text = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const SheetEditorPage(text: '')),
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    final id = widget.library.add(text);
    _open(id);
  }

  void _open(String id) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => SongPage(library: widget.library, songId: id),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Songs'),
        actions: [
          IconButton(
            tooltip: 'Chord lab',
            icon: const Icon(Icons.science_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChordLabPage()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newSong,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New song'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.library, _search]),
        builder: (context, _) {
          final songs = widget.library.search(_search.text);
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Search titles, artists and words',
                    helperText:
                        'Searches the words, not the chords: "am" finds '
                        '"amazing", not every song with an Am.',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              if (songs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('No songs found')),
                ),
              for (final song in songs)
                Dismissible(
                  key: ValueKey(song.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: theme.colorScheme.errorContainer,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    child: const Icon(Icons.delete_outline_rounded),
                  ),
                  onDismissed: (_) => widget.library.remove(song.id),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        song.key.isEmpty ? '–' : song.key,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    title: Text(song.title),
                    subtitle: Text(_details(song)),
                    onTap: () => _open(song.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _details(Song song) {
    final info = song.info;
    return [
      ?info.artist,
      if (song.key.isNotEmpty)
        'Key ${song.key}${song.keyIsGuessed ? ' (guessed)' : ''}',
      if (info.capo case final capo?) 'Capo $capo',
      if (info.tempo case final tempo?) '$tempo bpm',
      ?info.time,
    ].join(' · ');
  }
}
