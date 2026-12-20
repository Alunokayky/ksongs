import 'dart:io';
import 'package:material_ui/material_ui.dart';

class SongCover extends StatelessWidget {
  final String? coverPath;
  final double size;
  final double borderRadius;
  final bool isPlaying;

  const SongCover({
    super.key,
    required this.coverPath,
    this.size = 48,
    this.borderRadius = 8,
    this.isPlaying = false,
  });

  @override
  Widget build(BuildContext context) {
    const activeColor = Color(0xFF1DB954);
    final hasValidFile =
        coverPath != null && coverPath!.isNotEmpty && File(coverPath!).existsSync();

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isPlaying
                ? [
                    activeColor.withValues(alpha: 0.35),
                    const Color(0xFF191414),
                  ]
                : [
                    const Color(0xFF2E2E2E),
                    const Color(0xFF181818),
                  ],
          ),
        ),
        child: hasValidFile
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(coverPath!),
                    fit: BoxFit.cover,
                    cacheWidth: (size * 2).toInt(),
                    errorBuilder: (_, _, _) => _buildFallbackIcon(activeColor),
                  ),
                  if (isPlaying && size <= 64)
                    Container(
                      color: Colors.black.withValues(alpha: 0.45),
                      child: const Icon(
                        Icons.graphic_eq,
                        color: activeColor,
                        size: 24,
                      ),
                    ),
                ],
              )
            : _buildFallbackIcon(activeColor),
      ),
    );
  }

  Widget _buildFallbackIcon(Color activeColor) {
    final iconSize = size * 0.48;
    return Center(
      child: Icon(
        isPlaying
            ? Icons.graphic_eq
            : (size > 100 ? Icons.album : Icons.music_note),
        size: iconSize,
        color: isPlaying || size > 100 ? activeColor : Colors.white70,
      ),
    );
  }
}
