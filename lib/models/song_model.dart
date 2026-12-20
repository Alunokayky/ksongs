class SongModel {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String filePath;
  final Duration? duration;
  final String? coverPath;

  SongModel({
    required this.id,
    required this.title,
    this.artist = 'Artista Desconhecido',
    this.album = 'Álbum Desconhecido',
    required this.filePath,
    this.duration,
    this.coverPath,
  });

  SongModel copyWith({
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    String? coverPath,
  }) {
    return SongModel(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      filePath: filePath,
      duration: duration ?? this.duration,
      coverPath: coverPath ?? this.coverPath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'filePath': filePath,
      'durationMs': duration?.inMilliseconds,
      'coverPath': coverPath,
    };
  }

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
      coverPath: map['coverPath'],
    );
  }
}
