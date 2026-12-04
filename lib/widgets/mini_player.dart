import 'package:flutter/material.dart';
import '../screens/player_screen.dart';
import '../services/player_service.dart';
import '../theme.dart';
import 'cover_art.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final ps = PlayerService.instance;
    return ListenableBuilder(
      listenable: ps,
      builder: (context, _) {
        final t = ps.current;
        if (t == null) return const SizedBox.shrink();
        return GestureDetector(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlayerScreen())),
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(colors: [kPrimary.withValues(alpha: 0.9), const Color(0xFF3B82F6).withValues(alpha: 0.9)]),
            ),
            child: Row(
              children: [
                // Hero: tam ekran oynatıcıdaki kapağa yumuşak geçiş
                Hero(tag: 'now-playing-cover', child: CoverArt(track: t, size: 44, radius: 12)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                      if (t.artist != null)
                        Text(t.artist!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    ],
                  ),
                ),
                StreamBuilder<bool>(
                  stream: ps.player.playingStream,
                  initialData: ps.player.playing,
                  builder: (_, s) => IconButton(
                    color: Colors.white,
                    icon: Icon((s.data ?? false) ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 30),
                    onPressed: ps.togglePlay,
                  ),
                ),
                IconButton(color: Colors.white, icon: const Icon(Icons.skip_next_rounded), onPressed: () => ps.next()),
              ],
            ),
          ),
        );
      },
    );
  }
}
