import 'package:material_ui/material_ui.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';
import '../widgets/song_tile.dart';

class PlaylistsScreen extends StatefulWidget {
  final List<PlaylistModel> playlists;
  final AudioPlayerService audioService;
  final Future<void> Function(String name) onCreatePlaylist;
  final Future<void> Function(PlaylistModel playlist) onDeletePlaylist;
  final Future<void> Function(PlaylistModel playlist, SongModel song) onRemoveSong;
  final Future<void> Function(
      PlaylistModel playlist, int oldIndex, int newIndex) onReorderSongs;

  const PlaylistsScreen({
    super.key,
    required this.playlists,
    required this.audioService,
    required this.onCreatePlaylist,
    required this.onDeletePlaylist,
    required this.onRemoveSong,
    required this.onReorderSongs,
  });

  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen> {
  PlaylistModel? _selectedPlaylist;

  void _showCreateDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title:
            const Text('Nova Playlist', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Ex: Treino, Viagem, Favoritas...',
            hintStyle: TextStyle(color: Colors.white54),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF1DB954)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF1DB954), width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child:
                const Text('Cancelar', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1DB954)),
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await widget.onCreatePlaylist(name);
                if (context.mounted) Navigator.pop(context);
                setState(() {});
              }
            },
            child: const Text('Criar',
                style: TextStyle(
                    color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Se uma playlist estiver aberta, mostra as músicas com suporte a pressionar e arrastar
    if (_selectedPlaylist != null) {
      final playlist = _selectedPlaylist!;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => setState(() => _selectedPlaylist = null),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        playlist.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (playlist.songs.length > 1)
                        const Text(
                          'Segure e arraste para reordenar',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                if (playlist.songs.isNotEmpty)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1DB954),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () =>
                        widget.audioService.setQueueAndPlay(playlist.songs, 0),
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Tocar',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: playlist.songs.isEmpty
                ? const Center(
                    child: Text(
                      'Esta playlist está vazia.\nAdicione músicas pela aba Biblioteca.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                : ListenableBuilder(
                    listenable: widget.audioService,
                    builder: (context, _) {
                      return ReorderableListView.builder(
                        buildDefaultDragHandles: false,
                        itemCount: playlist.songs.length,
                        proxyDecorator: (child, index, animation) {
                          return Material(
                            elevation: 8,
                            color: const Color(0xFF282828),
                            borderRadius: BorderRadius.circular(10),
                            child: child,
                          );
                        },
                          onReorderItem: (oldIndex, newIndex) async {
                          await widget.onReorderSongs(
                              playlist, oldIndex, newIndex);
                          setState(() {});
                        },

                        itemBuilder: (context, index) {
                          final song = playlist.songs[index];
                          final isPlaying =
                              widget.audioService.currentSong?.id == song.id;

                          return ReorderableDelayedDragStartListener(
                            key: ValueKey('${playlist.id}_${song.id}'),
                            index: index,
                            child: SongTile(
                              song: song,
                              isPlaying: isPlaying,
                              onTap: () => widget.audioService
                                  .setQueueAndPlay(playlist.songs, index),
                              onPlayNext: () =>
                                  widget.audioService.playNextInQueue(song),
                              onAddToPlaylist: () {},
                              onRemoveFromPlaylist: () async {
                                await widget.onRemoveSong(playlist, song);
                                setState(() {});
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      );
    }

    // Lista geral de todas as playlists
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Suas Playlists',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1DB954),
                  foregroundColor: Colors.black,
                ),
                onPressed: _showCreateDialog,
                icon: const Icon(Icons.add),
                label: const Text('Nova',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
        Expanded(
          child: widget.playlists.isEmpty
              ? const Center(
                  child: Text(
                    'Nenhuma playlist criada ainda.\nToque em "+ Nova" para começar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              : ListView.builder(
                  itemCount: widget.playlists.length,
                  itemBuilder: (context, index) {
                    final playlist = widget.playlists[index];
                    return ListTile(
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.grey[850],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.queue_music,
                            color: Color(0xFF1DB954)),
                      ),
                      title: Text(
                        playlist.name,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${playlist.songs.length} música(s)',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 13),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.white54),
                        onPressed: () async {
                          await widget.onDeletePlaylist(playlist);
                          setState(() {});
                        },
                      ),
                      onTap: () => setState(() => _selectedPlaylist = playlist),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
