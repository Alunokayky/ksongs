import 'dart:io';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/song_model.dart';

class FileScannerService {
  static const List<String> _supportedExtensions = [
    '.mp3',
    '.wav',
    '.flac',
    '.m4a',
    '.ogg',
  ];

  Directory? _coversCacheDir;

  Future<Directory> _getCoversCacheDir() async {
    if (_coversCacheDir != null) return _coversCacheDir!;
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(appDir.path, 'ksongs_covers'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _coversCacheDir = dir;
    return dir;
  }

  Future<bool> _requestStoragePermission() async {
    if (!Platform.isAndroid) return true;

    final audioStatus = await Permission.audio.request();
    if (audioStatus.isGranted) return true;

    final storageStatus = await Permission.storage.request();
    return storageStatus.isGranted;
  }

  Future<List<SongModel>> pickAudioFiles() async {
    final hasPermission = await _requestStoragePermission();
    if (!hasPermission) return [];

    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'flac', 'm4a', 'ogg'],
    );

    if (files.isEmpty) return [];

    final List<SongModel> songs = [];
    for (final file in files) {
      if (file.path != null) {
        songs.add(await createSongFromPath(file.path!));
      }
    }
    return songs;
  }

  Future<List<SongModel>> pickFolderAndScan() async {
    final hasPermission = await _requestStoragePermission();
    if (!hasPermission) return [];

    // ignore: deprecated_member_use
    final String? directoryPath = await FilePicker.getDirectoryPath();
    if (directoryPath == null) return [];

    final dir = Directory(directoryPath);
    if (!await dir.exists()) return [];

    final List<SongModel> songs = [];
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        final ext = p.extension(entity.path).toLowerCase();
        if (_supportedExtensions.contains(ext)) {
          songs.add(await createSongFromPath(entity.path));
        }
      }
    }
    return songs;
  }

  // Lê metadados (título, artista, álbum) e extrai a capa embutida para o cache
  Future<SongModel> createSongFromPath(String filePath) async {
    final fileName = p.basenameWithoutExtension(filePath);
    String title = fileName;
    String artist = 'Artista Desconhecido';
    String album = 'Álbum Desconhecido';
    Duration? duration;
    String? coverPath;

    if (fileName.contains(' - ')) {
      final parts = fileName.split(' - ');
      artist = parts.first.trim();
      title = parts.sublist(1).join(' - ').trim();
    }

    final songId = filePath.hashCode.toString();

    try {
      final file = File(filePath);
      if (await file.exists()) {
        final metadata = readMetadata(file, getImage: true);

        if (metadata.title != null && metadata.title!.trim().isNotEmpty) {
          title = metadata.title!.trim();
        }
        if (metadata.artist != null && metadata.artist!.trim().isNotEmpty) {
          artist = metadata.artist!.trim();
        }
        if (metadata.album != null && metadata.album!.trim().isNotEmpty) {
          album = metadata.album!.trim();
        }
        if (metadata.duration != null) {
          duration = metadata.duration;
        }

        // Extrai a capa embutida e salva no cache local
        if (metadata.pictures.isNotEmpty) {
          final picture = metadata.pictures.first;
          if (picture.bytes.isNotEmpty) {
            final cacheDir = await _getCoversCacheDir();
            final cachedFile = File(p.join(cacheDir.path, 'cover_$songId.jpg'));
            if (!await cachedFile.exists()) {
              await cachedFile.writeAsBytes(picture.bytes, flush: true);
            }
            coverPath = cachedFile.path;
          }
        }
      }
    } catch (e) {
      debugPrint('Aviso ao ler metadados de $fileName: $e');
    }

    // Fallback: procura imagem de capa na mesma pasta (cover.jpg, folder.jpg, etc.)
    coverPath ??= await _findFolderCover(p.dirname(filePath));

    return SongModel(
      id: songId,
      title: title,
      artist: artist,
      album: album,
      filePath: filePath,
      duration: duration,
      coverPath: coverPath,
    );
  }

  Future<String?> _findFolderCover(String folderPath) async {
    const candidates = [
      'cover.jpg',
      'cover.png',
      'folder.jpg',
      'folder.png',
      'album.jpg',
      'front.jpg',
    ];
    for (final name in candidates) {
      final candidateFile = File(p.join(folderPath, name));
      if (await candidateFile.exists()) {
        return candidateFile.path;
      }
    }
    return null;
  }
}
