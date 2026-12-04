import 'package:flutter/material.dart';
import '../models.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/file_check.dart';
import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/cover_art.dart';
import 'player_screen.dart';
import 'video_screen.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final Playlist playlist;
  const PlaylistDetailScreen({super.key, required this.playlist});
  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  List<Track> _tracks = [];

  @override
  void initState() {
    super.initState();
    Db.instance.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    Db.instance.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final r = await Db.instance.playlistTracks(widget.playlist.id);
    if (mounted) setState(() => _tracks = r);
  }

  Future<void> _play(int i) async {
    final t = _tracks[i];
    if (!await trackFileOk(context, t)) return;
    if (!mounted) return;
    if (t.isVideo) {
      PlayerService.instance.player.pause();
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoScreen(track: t)));
    } else {
      final audio = _tracks.where((e) => !e.isVideo).toList();
      PlayerService.instance.playQueue(audio, audio.indexWhere((e) => e.id == t.id));
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlayerScreen()));
    }
  }

  void _playAll() {
    final i = _tracks.indexWhere((e) => !e.isVideo);
    if (i < 0) {
      showMsg(context, 'Listede çalınacak ses dosyası yok');
      return;
    }
    _play(i);
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    setState(() {
      final t = _tracks.removeAt(oldIndex);
      _tracks.insert(newIndex, t);
    });
    await Db.instance.reorderPlaylist(widget.playlist.id, _tracks.map((e) => e.id!).toList());
  }

  Future<void> _addSongs() async {
    final all = await Db.instance.tracks(Auth.userId!);
    final inList = _tracks.map((e) => e.id).toSet();
    final candidates = all.where((t) => !inList.contains(t.id)).toList();
    if (!mounted) return;
    if (candidates.isEmpty) {
      showMsg(context, 'Eklenecek başka parça yok');
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Parça ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
              for (final t in candidates)
                ListTile(
                  leading: CoverArt(track: t, size: 40, radius: 10),
                  title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.add_circle_outline_rounded),
                  onTap: () async {
                    await Db.instance.addToPlaylist(widget.playlist.id, t.id!);
                    if (c.mounted) Navigator.pop(c);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientBg(
      child: Scaffold(
        appBar: AppBar(title: Text(widget.playlist.name)),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addSongs,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Parça ekle'),
        ),
        body: _tracks.isEmpty
            ? Center(child: Text('Bu liste boş.', style: TextStyle(color: subtle(context, 0.6))))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: kPrimary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: _playAll,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Listeyi çal'),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Sıralamak için sağdaki ≡ simgesini tutup sürükle',
                          style: TextStyle(fontSize: 12, color: subtle(context, 0.5))),
                    ),
                  ),
                  Expanded(
                    child: ReorderableListView.builder(
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.only(bottom: 90, top: 4),
                      itemCount: _tracks.length,
                      onReorder: _reorder,
                      itemBuilder: (_, i) {
                        final t = _tracks[i];
                        return ListTile(
                          key: ValueKey('pl_${t.id}'),
                          leading: CoverArt(track: t, size: 44, radius: 12),
                          title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(t.isVideo ? 'Video' : (t.artist ?? 'Ses')),
                          onTap: () => _play(i),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline_rounded),
                                onPressed: () => Db.instance.removeFromPlaylist(widget.playlist.id, t.id!),
                              ),
                              ReorderableDragStartListener(
                                index: i,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle_rounded, color: subtle(context, 0.6)),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
