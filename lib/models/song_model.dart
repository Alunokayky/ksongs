class SongModel {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String filePath;
  final Duration? duration;

  SongModel({
    required this.id,
    required this.title,
    this.artist = 'Artista Desconhecido',
    this.album = 'Álbum Desconhecido',
    required this.filePath,
    this.duration,
  });

  // Converte a música para texto (Map/JSON) para salvar nas playlists locais
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'filePath': filePath,
      'durationMs': duration?.inMilliseconds,
    };
  }

  // Reconstrói o objeto SongModel a partir dos dados salvos no aparelho
  factory SongModel.fromMap(Map<String, dynamic> map) {
    return SongModel(
      id: map['id'] ?? '',
      title: map['title'] ?? 'Sem Título',
      artist: map['artist'] ?? 'Artista Desconhecido',
      album: map['album'] ?? 'Álbum Desconhecido',
      filePath: map['filePath'] ?? '',
      duration: map['durationMs'] != null
          ? Duration(milliseconds: map['durationMs'])
          : null,
    );
  }
}
