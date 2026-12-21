import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../services/audio_player_service.dart';
import '../services/file_scanner_service.dart';
import '../services/storage_service.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_tile.dart';
import 'player_screen.dart';
import 'playlists_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AudioPlayerService _audioService = AudioPlayerService();
  final FileScannerService _scannerService = FileScannerService();
  final StorageService _storageService = StorageService();
  final TextEditingController _searchController = TextEditingController();

  List<SongModel> _allSongs = [];
  List<PlaylistModel> _playlists = [];
  String _searchQuery = '';
  int _selectedTab = 0; // 0 = Biblioteca, 1 = Playlists
  bool _isLoading = true;

    @override
  void initState() {
    super.initState();
    _initPermissionsAndData();
  }

  Future<void> _initPermissionsAndData() async {
    if (Platform.isAndroid) {
      await Permission.audio.request();
      await Permission.notification.request();
    }
    await _loadSavedData();
  }

  Future<void> _loadSavedData() async {
    final savedSongs = await _storageService.loadLibrary();
    final savedPlaylists = await _storageService.loadPlaylists();
    if (!mounted) return;
    setState(() {
      _allSongs = savedSongs;
      _playlists = savedPlaylists;
      _isLoading = false;
    });
    _refreshMissingCovers();
  }


  // Extrai capas em segundo plano para músicas que já estavam salvas sem capa
  Future<void> _refreshMissingCovers() async {
    bool updated = false;
    final Map<String, SongModel> updatedById = {};

    for (int i = 0; i < _allSongs.length; i++) {
      final song = _allSongs[i];
      final hasCover =
          song.coverPath != null && File(song.coverPath!).existsSync();
      if (!hasCover && File(song.filePath).existsSync()) {
        final refreshed =
            await _scannerService.createSongFromPath(song.filePath);
        if (refreshed.coverPath != null || refreshed.title != song.title) {
          _allSongs[i] = refreshed;
          updatedById[song.id] = refreshed;
          updated = true;
        }
      }
    }

    if (updated && mounted) {
      for (final playlist in _playlists) {
        for (int i = 0; i < playlist.songs.length; i++) {
          final replacement = updatedById[playlist.songs[i].id];
          if (replacement != null) {
            playlist.songs[i] = replacement;
          }
        }
      }
      setState(() {});
      await _storageService.saveLibrary(_allSongs);
      await _storageService.savePlaylists(_playlists);
    }
  }

  Future<void> _mergeAndSaveSongs(List<SongModel> newSongs) async {
    if (newSongs.isEmpty) return;
    final existingPaths = _allSongs.map((s) => s.filePath).toSet();
    final uniqueNew =
        newSongs.where((s) => !existingPaths.contains(s.filePath)).toList();

    if (uniqueNew.isNotEmpty) {
      setState(() {
        _allSongs.addAll(uniqueNew);
      });
      await _storageService.saveLibrary(_allSongs);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${uniqueNew.length} nova(s) música(s) adicionada(s)!'),
          backgroundColor: const Color(0xFF1DB954),
        ),
      );
    }
  }

  Future<void> _importFiles() async {
    final songs = await _scannerService.pickAudioFiles();
    await _mergeAndSaveSongs(songs);
  }

  Future<void> _importFolder() async {
    final songs = await _scannerService.pickFolderAndScan();
    await _mergeAndSaveSongs(songs);
  }

  Future<void> _createPlaylist(String name) async {
    final newPlaylist = PlaylistModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
    );
    setState(() {
      _playlists.add(newPlaylist);
    });
    await _storageService.savePlaylists(_playlists);
  }

  Future<void> _deletePlaylist(PlaylistModel playlist) async {
    setState(() {
      _playlists.removeWhere((p) => p.id == playlist.id);
    });
    await _storageService.savePlaylists(_playlists);
  }

  Future<void> _removeSongFromPlaylist(
      PlaylistModel playlist, SongModel song) async {
    setState(() {
      playlist.songs.removeWhere((s) => s.id == song.id);
    });
    await _storageService.savePlaylists(_playlists);
  }

  Future<void> _reorderSongsInPlaylist(
      PlaylistModel playlist, int oldIndex, int newIndex) async {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final movedSong = playlist.songs.removeAt(oldIndex);
      playlist.songs.insert(newIndex, movedSong);
    });
    await _storageService.savePlaylists(_playlists);
  }

  void _showAddToPlaylistSheet(SongModel song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Adicionar à Playlist',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (_playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Crie uma playlist primeiro na aba Playlists.',
                    style: TextStyle(color: Colors.white60),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _playlists.length,
                    itemBuilder: (context, index) {
                      final playlist = _playlists[index];
                      return ListTile(
                        leading: const Icon(Icons.queue_music,
                            color: Color(0xFF1DB954)),
                        title: Text(playlist.name,
                            style: const TextStyle(color: Colors.white)),
                        onTap: () async {
                          final alreadyExists =
                              playlist.songs.any((s) => s.id == song.id);
                          if (!alreadyExists) {
                            playlist.songs.add(song);
                            await _storageService.savePlaylists(_playlists);
                          }
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(alreadyExists
                                    ? 'Música já está em "${playlist.name}"'
                                    : 'Adicionada a "${playlist.name}"'),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  List<SongModel> get _filteredSongs {
    if (_searchQuery.isEmpty) return _allSongs;
    final query = _searchQuery.toLowerCase();
    return _allSongs.where((song) {
      return song.title.toLowerCase().contains(query) ||
          song.artist.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _audioService.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.headphones, color: Color(0xFF1DB954)),
            SizedBox(width: 10),
            Text(
              'Ksongs',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.audio_file, color: Colors.white),
            tooltip: 'Adicionar arquivos de música',
            onPressed: _importFiles,
          ),
          IconButton(
            icon: const Icon(Icons.create_new_folder, color: Colors.white),
            tooltip: 'Escanear pasta inteira',
            onPressed: _importFolder,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF1DB954)),
            )
          : Column(
              children: [
                Expanded(
                  child: _selectedTab == 0
                      ? _buildLibraryTab()
                      : PlaylistsScreen(
                          playlists: _playlists,
                          audioService: _audioService,
                          onCreatePlaylist: _createPlaylist,
                          onDeletePlaylist: _deletePlaylist,
                          onRemoveSong: _removeSongFromPlaylist,
                          onReorderSongs: _reorderSongsInPlaylist,
                        ),
                ),
                MiniPlayer(
                  audioService: _audioService,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            PlayerScreen(audioService: _audioService),
                      ),
                    );
                  },
                ),
              ],
            ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF181818),
        selectedItemColor: const Color(0xFF1DB954),
        unselectedItemColor: Colors.white60,
        currentIndex: _selectedTab,
        onTap: (index) => setState(() => _selectedTab = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music),
            label: 'Biblioteca',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.queue_music),
            label: 'Playlists',
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryTab() {
    final songs = _filteredSongs;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Buscar música ou artista...',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFF282828),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
        ),
        Expanded(
          child: songs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.music_off,
                          size: 64, color: Colors.white24),
                      const SizedBox(height: 12),
                      Text(
                        _allSongs.isEmpty
                            ? 'Sua biblioteca está vazia.'
                            : 'Nenhuma música encontrada na busca.',
                        style: const TextStyle(color: Colors.white60),
                      ),
                      if (_allSongs.isEmpty) ...[
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1DB954),
                            foregroundColor: Colors.black,
                          ),
                          onPressed: _importFolder,
                          icon: const Icon(Icons.folder_open),
                          label: const Text(
                            'Selecionar Pasta de Músicas',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              : ListenableBuilder(
                  listenable: _audioService,
                  builder: (context, _) {
                    return ListView.builder(
                      itemCount: songs.length,
                      itemBuilder: (context, index) {
                        final song = songs[index];
                        final isPlaying =
                            _audioService.currentSong?.id == song.id;
                        return SongTile(
                          song: song,
                          isPlaying: isPlaying,
                          onTap: () =>
                              _audioService.setQueueAndPlay(songs, index),
                          onPlayNext: () {
                            _audioService.playNextInQueue(song);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Adicionada para tocar em seguida'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          },
                          onAddToPlaylist: () => _showAddToPlaylistSheet(song),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
