import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';

class StorageService {
  static const String _playlistsKey = 'ksongs_playlists';
  static const String _libraryKey = 'ksongs_library';

  // Salva todas as playlists no dispositivo
  Future<void> savePlaylists(List<PlaylistModel> playlists) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedList =
        playlists.map((playlist) => jsonEncode(playlist.toMap())).toList();
    await prefs.setStringList(_playlistsKey, encodedList);
  }

  // Carrega as playlists salvas no dispositivo
  Future<List<PlaylistModel>> loadPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final encodedList = prefs.getStringList(_playlistsKey) ?? [];
    return encodedList
        .map((item) => PlaylistModel.fromMap(jsonDecode(item)))
        .toList();
  }

  // Salva a biblioteca principal de músicas importadas
  Future<void> saveLibrary(List<SongModel> songs) async {
    final prefs = await SharedPreferences.getInstance();
    final encodedList =
        songs.map((song) => jsonEncode(song.toMap())).toList();
    await prefs.setStringList(_libraryKey, encodedList);
  }

  // Carrega a biblioteca principal de músicas salvas
  Future<List<SongModel>> loadLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final encodedList = prefs.getStringList(_libraryKey) ?? [];
    return encodedList
        .map((item) => SongModel.fromMap(jsonDecode(item)))
        .toList();
  }
}
