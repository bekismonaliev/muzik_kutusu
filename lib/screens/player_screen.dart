import 'package:flutter/material.dart';
import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/cover_art.dart';
import '../widgets/equalizer.dart';

String _fmt(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  void _sleepSheet(BuildContext context) {
    final ps = PlayerService.instance;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Uyku zamanlayıcısı', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
            for (final m in [10, 15, 30, 60])
              ListTile(
                leading: const Icon(Icons.bedtime_rounded),
                title: Text('$m dakika sonra durdur'),
                onTap: () {
                  ps.setSleep(Duration(minutes: m));
                  Navigator.pop(c);
                  showMsg(context, 'Müzik $m dakika sonra duracak');
                },
              ),
            if (ps.sleepEnd != null)
              ListTile(
                leading: const Icon(Icons.alarm_off_rounded),
                title: const Text('Zamanlayıcıyı iptal et'),
                onTap: () {
                  ps.setSleep(null);
                  Navigator.pop(c);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ps = PlayerService.instance;
    return GradientBg(
      child: ListenableBuilder(
        listenable: ps,
        builder: (context, _) {
          final t = ps.current;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Şimdi çalıyor', style: TextStyle(fontSize: 18)),
              actions: [
                if (t != null)
                  IconButton(
                    tooltip: t.isFavorite ? 'Favoriden çıkar' : 'Favorilere ekle',
                    icon: Icon(
                      t.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: t.isFavorite ? Colors.pinkAccent : null,
                    ),
                    onPressed: ps.toggleFavorite,
                  ),
              ],
            ),
            body: t == null
                ? Center(child: Text('Çalan parça yok', style: TextStyle(color: subtle(context, 0.6))))
                : SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          Hero(
                            tag: 'now-playing-cover',
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(40),
                                boxShadow: [
                                  BoxShadow(color: kPrimary.withValues(alpha: 0.5), blurRadius: 40, offset: const Offset(0, 20)),
                                ],
                              ),
                              child: CoverArt(track: t, size: 230, radius: 40),
                            ),
                          ),
                          const SizedBox(height: 24),
                          StreamBuilder<bool>(
                            stream: ps.player.playingStream,
                            initialData: ps.player.playing,
                            builder: (_, s) => Equalizer(playing: s.data ?? false, height: 48),
                          ),
                          const SizedBox(height: 16),
                          Text(t.title,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                          if (t.artist != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(t.artist!, style: TextStyle(color: subtle(context, 0.65))),
                            ),
                          if (ps.error != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(ps.error!, style: const TextStyle(color: Colors.redAccent)),
                            ),
                          const SizedBox(height: 12),
                          StreamBuilder<Duration>(
                            stream: ps.player.positionStream,
                            builder: (_, s) {
                              final pos = s.data ?? Duration.zero;
                              final dur = ps.player.duration ?? Duration.zero;
                              final max = dur.inMilliseconds <= 0 ? 1.0 : dur.inMilliseconds.toDouble();
                              final val = pos.inMilliseconds.toDouble().clamp(0.0, max);
                              return Column(
                                children: [
                                  Slider(
                                    value: val,
                                    max: max,
                                    activeColor: kAccent,
                                    onChanged: (v) => ps.player.seek(Duration(milliseconds: v.toInt())),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [Text(_fmt(pos)), Text(_fmt(dur))],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                icon: Icon(Icons.shuffle_rounded, color: ps.shuffle ? kAccent : subtle(context, 0.5)),
                                onPressed: ps.toggleShuffle,
                              ),
                              IconButton(iconSize: 40, icon: const Icon(Icons.skip_previous_rounded), onPressed: ps.previous),
                              StreamBuilder<bool>(
                                stream: ps.player.playingStream,
                                initialData: ps.player.playing,
                                builder: (_, s) => Container(
                                  decoration: const BoxDecoration(shape: BoxShape.circle, color: kPrimary),
                                  child: IconButton(
                                    color: Colors.white,
                                    iconSize: 44,
                                    padding: const EdgeInsets.all(12),
                                    icon: Icon((s.data ?? false) ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                    onPressed: ps.togglePlay,
                                  ),
                                ),
                              ),
                              IconButton(iconSize: 40, icon: const Icon(Icons.skip_next_rounded), onPressed: () => ps.next()),
                              IconButton(
                                icon: Icon(
                                  ps.repeat == LoopType.one ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                                  color: ps.repeat == LoopType.off ? subtle(context, 0.5) : kAccent,
                                ),
                                onPressed: ps.cycleRepeat,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            children: [
                              PopupMenuButton<double>(
                                initialValue: ps.speed,
                                tooltip: 'Oynatma hızı',
                                onSelected: ps.setSpeed,
                                itemBuilder: (_) => [
                                  for (final s in [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
                                    PopupMenuItem(value: s, child: Text('${s}x')),
                                ],
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.speed_rounded, color: ps.speed != 1.0 ? kAccent : null),
                                      const SizedBox(width: 8),
                                      Text('${ps.speed}x', style: const TextStyle(fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _sleepSheet(context),
                                icon: Icon(Icons.bedtime_rounded, color: ps.sleepEnd != null ? kAccent : null),
                                label: Text(ps.sleepEnd != null ? 'Zamanlayıcı açık' : 'Uyku zamanlayıcısı'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }
}
