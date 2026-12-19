import 'package:flutter/material.dart';
import '../models/song_model.dart';

class SongTile extends StatelessWidget {
  final SongModel song;
  final bool isPlaying;
  final VoidCallback onTap;
  final VoidCallback onPlayNext;
  final VoidCallback onAddToPlaylist;
  final VoidCallback? onRemoveFromPlaylist;

  const SongTile({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.onTap,
    required this.onPlayNext,
    required this.onAddToPlaylist,
    this.onRemoveFromPlaylist,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = const Color(0xFF1DB954); // Verde estilo Spotify

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onTap,
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isPlaying ? activeColor.withValues(alpha: 0.2) : Colors.grey[850],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          isPlaying ? Icons.graphic_eq : Icons.music_note,
          color: isPlaying ? activeColor : Colors.white70,
        ),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isPlaying ? activeColor : Colors.white,
          fontWeight: isPlaying ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        song.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white60, fontSize: 13),
      ),
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: Colors.white70),
        color: Colors.grey[900],
        onSelected: (value) {
          if (value == 'next') onPlayNext();
          if (value == 'playlist') onAddToPlaylist();
          if (value == 'remove' && onRemoveFromPlaylist != null) {
            onRemoveFromPlaylist!();
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'next',
            child: Row(
              children: [
                Icon(Icons.queue_play_next, color: Colors.white70, size: 20),
                SizedBox(width: 10),
                Text('Tocar em seguida', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          const PopupMenuItem(
            value: 'playlist',
            child: Row(
              children: [
                Icon(Icons.playlist_add, color: Colors.white70, size: 20),
                SizedBox(width: 10),
                Text('Adicionar à playlist', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          if (onRemoveFromPlaylist != null)
            const PopupMenuItem(
              value: 'remove',
              child: Row(
                children: [
                  Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 20),
                  SizedBox(width: 10),
                  Text('Remover da playlist', style: TextStyle(color: Colors.redAccent)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
