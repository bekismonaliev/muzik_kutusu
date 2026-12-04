import 'package:flutter/material.dart';
import '../models.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../theme.dart';
import 'playlist_detail_screen.dart';

class PlaylistsScreen extends StatefulWidget {
  const PlaylistsScreen({super.key});
  @override
  State<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<PlaylistsScreen> {
  List<Playlist> _lists = [];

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
    final r = await Db.instance.playlists(Auth.userId!);
    if (mounted) setState(() => _lists = r);
  }

  Future<void> _create() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yeni çalma listesi'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Liste adı')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Oluştur')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await Db.instance.createPlaylist(Auth.userId!, name);
    } else if (name != null && mounted) {
      showMsg(context, 'Liste adı boş olamaz');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Çalma Listeleri')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Yeni liste'),
      ),
      body: _lists.isEmpty
          ? Center(
              child: Text('Henüz çalma listen yok.', style: TextStyle(color: subtle(context, 0.6))),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
              itemCount: _lists.length,
              itemBuilder: (_, i) {
                final l = _lists[i];
                return Card(
                  color: subtle(context, 0.07),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    leading: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [kPrimary, kAccent]),
                      ),
                      child: const Icon(Icons.queue_music_rounded),
                    ),
                    title: Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${l.count} parça'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        await Db.instance.deletePlaylist(l.id);
                        if (context.mounted) showMsg(context, 'Liste silindi');
                      },
                    ),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => PlaylistDetailScreen(playlist: l))),
                  ),
                );
              },
            ),
    );
  }
}
