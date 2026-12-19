
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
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

  // Solicita permissão de armazenamento no Android (no Windows retorna true direto)
  Future<bool> _requestStoragePermission() async {
    if (!Platform.isAndroid) return true;

    final audioStatus = await Permission.audio.request();
    if (audioStatus.isGranted) return true;

    final storageStatus = await Permission.storage.request();
    return storageStatus.isGranted;
  }

  // Permite selecionar um ou vários arquivos de música diretamente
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
        songs.add(_createSongFromPath(file.path!));
      }
    }
    return songs;
  }

  // Permite selecionar uma pasta e varre todas as músicas dentro dela (e subpastas)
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
          songs.add(_createSongFromPath(entity.path));
        }
      }
    }
    return songs;
  }

  // Extrai o nome limpo do arquivo para usar como título inicial
  SongModel _createSongFromPath(String filePath) {
    final fileName = p.basenameWithoutExtension(filePath);
    String title = fileName;
    String artist = 'Artista Desconhecido';

    if (fileName.contains(' - ')) {
      final parts = fileName.split(' - ');
      artist = parts.first.trim();
      title = parts.sublist(1).join(' - ').trim();
    }

    return SongModel(
      id: filePath.hashCode.toString(),
      title: title,
      artist: artist,
      filePath: filePath,
    );
  }
}
