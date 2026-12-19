import 'song_model.dart';

class PlaylistModel {
  final String id;
  String name;
  List<SongModel> songs;

  PlaylistModel({
    required this.id,
    required this.name,
    List<SongModel>? songs,
  }) : songs = songs ?? [];

  // Converte a playlist inteira para texto (Map/JSON) para salvar no aparelho
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'songs': songs.map((song) => song.toMap()).toList(),
    };
  }

  // Reconstrói a playlist a partir dos dados salvos localmente
  factory PlaylistModel.fromMap(Map<String, dynamic> map) {
    final rawSongs = map['songs'] as List<dynamic>? ?? [];
    return PlaylistModel(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Playlist Sem Nome',
      songs: rawSongs
          .map((item) => SongModel.fromMap(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }
}
