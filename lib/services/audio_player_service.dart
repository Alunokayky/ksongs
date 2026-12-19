import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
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
    // Atualiza a interface sempre que o estado de reprodução mudar
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _handleSongCompleted();
      }
      notifyListeners();
    });
  }

  // Carrega uma lista de músicas na fila e inicia a faixa escolhida
  Future<void> setQueueAndPlay(List<SongModel> songs, int startIndex) async {
    if (songs.isEmpty || startIndex < 0 || startIndex >= songs.length) return;
    _queue = List.from(songs);
    _currentIndex = startIndex;
    await _playCurrent();
  }

  // Toca a música no índice atual
  Future<void> _playCurrent() async {
    final song = currentSong;
    if (song == null) return;

    try {
      await _player.setFilePath(song.filePath);
      await _player.play();
      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao reproduzir arquivo: $e');
    }
  }

  // Alterna entre Play e Pause
  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    notifyListeners();
  }

  // Para a reprodução e volta ao início da faixa
  Future<void> stop() async {
    await _player.stop();
    await _player.seek(Duration.zero);
    notifyListeners();
  }

  // Avança ou retrocede na barra de progresso
  Future<void> seek(Duration position) async {
    await _player.seek(position);
  }

  // Próxima faixa (respeitando modo aleatório e repetição)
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

  // Faixa anterior (reinicia se já passou de 3 segundos, ou volta para anterior)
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

  // Adiciona uma música logo após a faixa atual na fila
  void playNextInQueue(SongModel song) {
    if (_queue.isEmpty) {
      setQueueAndPlay([song], 0);
      return;
    }
    _queue.insert(_currentIndex + 1, song);
    notifyListeners();
  }

  // Liga/desliga o modo aleatório
  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  // Alterna entre: Desligado -> Repetir Tudo -> Repetir Uma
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

  // Decide o que fazer quando uma música chega ao fim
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
