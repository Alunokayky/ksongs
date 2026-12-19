import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models/song_model.dart';

enum RepeatOption { off, all, one }

class AudioPlayerService extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();

  List<SongModel> _queue = [];
  int _currentIndex = -1;
  bool _isShuffle = false;
  RepeatOption _repeatOption = RepeatOption.off;

  List<SongModel> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  bool get isShuffle => _isShuffle;
  RepeatOption get repeatOption => _repeatOption;

  SongModel? get currentSong =>
      (_currentIndex >= 0 && _currentIndex < _queue.length)
          ? _queue[_currentIndex]
          : null;

  bool get isPlaying => _player.playing;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  AudioPlayerService() {
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _handleSongCompleted();
      }
      notifyListeners();
    });
  }

  Future<void> setQueueAndPlay(List<SongModel> songs, int startIndex) async {
    if (songs.isEmpty || startIndex < 0 || startIndex >= songs.length) return;
    _queue = List.from(songs);
    _currentIndex = startIndex;
    await _playCurrent();
  }

  // Toca a música atual enviando os metadados para a tela de bloqueio (RF05 e RF06)
  Future<void> _playCurrent() async {
    final song = currentSong;
    if (song == null) return;

    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final audioSource = AudioSource.file(
          song.filePath,
          tag: MediaItem(
            id: song.id,
            title: song.title,
            artist: song.artist,
            album: song.album,
          ),
        );
        await _player.setAudioSource(audioSource);
      } else {
        await _player.setFilePath(song.filePath);
      }
      await _player.play();
      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao reproduzir arquivo: $e');
    }
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    notifyListeners();
  }

  Future<void> stop() async {
    await _player.stop();
    await _player.seek(Duration.zero);
    notifyListeners();
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;

    if (_isShuffle && _queue.length > 1) {
      final random = Random();
      int nextIndex = _currentIndex;
      while (nextIndex == _currentIndex) {
        nextIndex = random.nextInt(_queue.length);
      }
      _currentIndex = nextIndex;
      await _playCurrent();
      return;
    }

    if (_currentIndex + 1 < _queue.length) {
      _currentIndex++;
      await _playCurrent();
    } else if (_repeatOption == RepeatOption.all) {
      _currentIndex = 0;
      await _playCurrent();
    } else {
      await stop();
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    if (_player.position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    if (_currentIndex - 1 >= 0) {
      _currentIndex--;
      await _playCurrent();
    } else if (_repeatOption == RepeatOption.all) {
      _currentIndex = _queue.length - 1;
      await _playCurrent();
    } else {
      await seek(Duration.zero);
    }
  }

  void playNextInQueue(SongModel song) {
    if (_queue.isEmpty) {
      setQueueAndPlay([song], 0);
      return;
    }
    _queue.insert(_currentIndex + 1, song);
    notifyListeners();
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  void cycleRepeatOption() {
    switch (_repeatOption) {
      case RepeatOption.off:
        _repeatOption = RepeatOption.all;
        break;
      case RepeatOption.all:
        _repeatOption = RepeatOption.one;
        break;
      case RepeatOption.one:
        _repeatOption = RepeatOption.off;
        break;
    }
    notifyListeners();
  }

  Future<void> _handleSongCompleted() async {
    if (_repeatOption == RepeatOption.one) {
      await seek(Duration.zero);
      await _player.play();
    } else {
      await next();
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
