import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models/song_model.dart';

enum RepeatOption { off, all, one }

class AudioPlayerService extends ChangeNotifier {
  late final AudioPlayer _player;
  AndroidEqualizer? _equalizer;
  AndroidLoudnessEnhancer? _loudnessEnhancer;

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
    _initPlayer();
    _initAudioSession();
    _listenToPlayerStreams();
  }

  void _initPlayer() {
    if (Platform.isAndroid) {
      _equalizer = AndroidEqualizer();
      _loudnessEnhancer = AndroidLoudnessEnhancer();
      _player = AudioPlayer(
        audioPipeline: AudioPipeline(
          androidAudioEffects: [
            _loudnessEnhancer!,
            _equalizer!,
          ],
        ),
      );
      _loudnessEnhancer!.setEnabled(true);
      _loudnessEnhancer!.setTargetGain(0.15);
      _equalizer!.setEnabled(true);
    } else {
      _player = AudioPlayer();
    }
  }

  Future<void> _initAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      session.becomingNoisyEventStream.listen((_) {
        if (_player.playing) {
          _player.pause();
        }
      });
    } catch (e) {
      debugPrint('Erro ao configurar AudioSession: $e');
    }
  }

  void _listenToPlayerStreams() {
    _player.currentIndexStream.listen((index) {
      if (index != null && index >= 0 && index < _queue.length) {
        _currentIndex = index;
        notifyListeners();
      }
    });

    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (_repeatOption == RepeatOption.off) {
          _player.pause();
          _player.seek(Duration.zero, index: 0);
        }
      }
      notifyListeners();
    });

    _player.shuffleModeEnabledStream.listen((enabled) {
      _isShuffle = enabled;
      notifyListeners();
    });

    _player.loopModeStream.listen((loopMode) {
      switch (loopMode) {
        case LoopMode.off:
          _repeatOption = RepeatOption.off;
          break;
        case LoopMode.all:
          _repeatOption = RepeatOption.all;
          break;
        case LoopMode.one:
          _repeatOption = RepeatOption.one;
          break;
      }
      notifyListeners();
    });
  }

  AudioSource _createAudioSource(SongModel song) {
    if (Platform.isAndroid || Platform.isIOS) {
      Uri? artUri;
      final String? coverPath = song.coverPath;
      if (coverPath != null &&
          coverPath.isNotEmpty &&
          File(coverPath).existsSync()) {
        artUri = Uri.file(coverPath);
      }

      return AudioSource.file(
        song.filePath,
        tag: MediaItem(
          id: song.id,
          title: song.title,
          artist: song.artist,
          album: song.album,
          duration: song.duration,
          artUri: artUri,
        ),
      );
    } else {
      return AudioSource.file(song.filePath);
    }
  }

  Future<void> setQueueAndPlay(List<SongModel> songs, int startIndex) async {
    if (songs.isEmpty || startIndex < 0 || startIndex >= songs.length) return;

    _queue = List.from(songs);
    _currentIndex = startIndex;
    notifyListeners();

    try {
      final sources = _queue.map(_createAudioSource).toList();
      await _player.setAudioSources(
        sources,
        initialIndex: startIndex,
        initialPosition: Duration.zero,
      );

      await _player.play();
      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao carregar fila de reprodução: $e');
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
    if (_player.hasNext) {
      await _player.seekToNext();
      if (!_player.playing) await _player.play();
    } else if (_repeatOption == RepeatOption.all) {
      await _player.seek(Duration.zero, index: 0);
      if (!_player.playing) await _player.play();
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_player.position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }
    if (_player.hasPrevious) {
      await _player.seekToPrevious();
      if (!_player.playing) await _player.play();
    } else if (_repeatOption == RepeatOption.all) {
      await _player.seek(Duration.zero, index: _queue.length - 1);
      if (!_player.playing) await _player.play();
    } else {
      await seek(Duration.zero);
    }
  }

  Future<void> playNextInQueue(SongModel song) async {
    if (_queue.isEmpty) {
      await setQueueAndPlay([song], 0);
      return;
    }
    final insertIndex = _currentIndex + 1;
    _queue.insert(insertIndex, song);
    await _player.insertAudioSource(insertIndex, _createAudioSource(song));
    notifyListeners();
  }

  Future<void> reorderQueue(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _queue.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex < 0 || newIndex >= _queue.length) return;

    final movedSong = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, movedSong);
    await _player.moveAudioSource(oldIndex, newIndex);
    notifyListeners();
  }

  Future<void> toggleShuffle() async {
    final enable = !_isShuffle;
    if (enable) {
      await _player.shuffle();
    }
    await _player.setShuffleModeEnabled(enable);
    _isShuffle = enable;
    notifyListeners();
  }

  Future<void> cycleRepeatOption() async {
    switch (_repeatOption) {
      case RepeatOption.off:
        await _player.setLoopMode(LoopMode.all);
        _repeatOption = RepeatOption.all;
        break;
      case RepeatOption.all:
        await _player.setLoopMode(LoopMode.one);
        _repeatOption = RepeatOption.one;
        break;
      case RepeatOption.one:
        await _player.setLoopMode(LoopMode.off);
        _repeatOption = RepeatOption.off;
        break;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
