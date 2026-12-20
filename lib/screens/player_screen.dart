import 'package:material_ui/material_ui.dart';
import '../services/audio_player_service.dart';
import '../utils/time_formatter.dart';
import '../widgets/song_cover.dart';

class PlayerScreen extends StatelessWidget {
  final AudioPlayerService audioService;

  const PlayerScreen({super.key, required this.audioService});

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF1DB954);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down,
              size: 32, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'TOCANDO AGORA',
          style:
              TextStyle(fontSize: 13, letterSpacing: 1.5, color: Colors.white70),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.queue_music, color: Colors.white),
            tooltip: 'Fila de reprodução',
            onPressed: () => _showQueueModal(context),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: audioService,
        builder: (context, _) {
          final song = audioService.currentSong;
          if (song == null) {
            return const Center(
              child: Text(
                'Nenhuma música selecionada',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Flexible(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        constraints: const BoxConstraints(
                            maxWidth: 320, maxHeight: 320),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: SongCover(
                          coverPath: song.coverPath,
                          size: 320,
                          borderRadius: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Column(
                    children: [
                      Text(
                        song.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        song.artist,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  StreamBuilder<Duration>(
                    stream: audioService.positionStream,
                    builder: (context, posSnapshot) {
                      final position = posSnapshot.data ?? Duration.zero;
                      return StreamBuilder<Duration?>(
                        stream: audioService.durationStream,
                        builder: (context, durSnapshot) {
                          final duration = durSnapshot.data ?? Duration.zero;
                          final maxMs = duration.inMilliseconds > 0
                              ? duration.inMilliseconds.toDouble()
                              : 1.0;
                          final currentMs = position.inMilliseconds
                              .clamp(0, duration.inMilliseconds)
                              .toDouble();

                          return Column(
                            children: [
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  activeTrackColor: activeColor,
                                  inactiveTrackColor: Colors.white24,
                                  thumbColor: Colors.white,
                                  thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 6),
                                  trackHeight: 4,
                                ),
                                child: Slider(
                                  value: currentMs,
                                  max: maxMs,
                                  onChanged: (value) {
                                    audioService.seek(
                                        Duration(milliseconds: value.toInt()));
                                  },
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      TimeFormatter.formatDuration(position),
                                      style: const TextStyle(
                                          color: Colors.white60, fontSize: 12),
                                    ),
                                    Text(
                                      TimeFormatter.formatDuration(duration),
                                      style: const TextStyle(
                                          color: Colors.white60, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.shuffle,
                          color: audioService.isShuffle
                              ? activeColor
                              : Colors.white60,
                        ),
                        onPressed: audioService.toggleShuffle,
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_previous,
                            color: Colors.white, size: 38),
                        onPressed: audioService.previous,
                      ),
                      Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          iconSize: 40,
                          icon: Icon(
                            audioService.isPlaying
                                ? Icons.pause
                                : Icons.play_arrow,
                            color: Colors.black,
                          ),
                          onPressed: audioService.togglePlayPause,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next,
                            color: Colors.white, size: 38),
                        onPressed: audioService.next,
                      ),
                      IconButton(
                        icon: Icon(
                          audioService.repeatOption == RepeatOption.one
                              ? Icons.repeat_one
                              : Icons.repeat,
                          color: audioService.repeatOption != RepeatOption.off
                              ? activeColor
                              : Colors.white60,
                        ),
                        onPressed: audioService.cycleRepeatOption,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showQueueModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return ListenableBuilder(
          listenable: audioService,
          builder: (context, _) {
            final queue = audioService.queue;
            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Fila de Reprodução',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Divider(color: Colors.white24, height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: queue.length,
                    itemBuilder: (context, index) {
                      final item = queue[index];
                      final isCurrent = index == audioService.currentIndex;
                      return ListTile(
                        leading: SongCover(
                          coverPath: item.coverPath,
                          size: 40,
                          borderRadius: 6,
                          isPlaying: isCurrent,
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isCurrent
                                ? const Color(0xFF1DB954)
                                : Colors.white,
                            fontWeight: isCurrent
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          item.artist,
                          style: const TextStyle(
                              color: Colors.white60, fontSize: 12),
                        ),
                        onTap: () {
                          audioService.setQueueAndPlay(queue, index);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
