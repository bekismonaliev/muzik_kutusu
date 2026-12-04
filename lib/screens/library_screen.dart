import 'dart:io';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../models.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/file_check.dart';
import '../services/player_service.dart';
import '../theme.dart';
import '../widgets/cover_art.dart';
import 'login_screen.dart';
import 'player_screen.dart';
import 'video_screen.dart';

const _videoExt = ['mp4', 'mov', 'mkv', 'webm', '3gp', 'm4v'];
const _audioExt = ['mp3', 'm4a', 'wav', 'aac', 'flac', 'ogg'];

enum _Filter { all, fav, recent }

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<Track> _all = [];
  String _query = '';
  bool _loading = true;
  _Filter _filter = _Filter.all;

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
    final uid = Auth.userId;
    if (uid == null) return;
    final r = await Db.instance.tracks(uid);
    if (!mounted) return;
    setState(() {
      _all = r;
      _loading = false;
    });
  }

  List<Track> get _visible {
    var l = List<Track>.of(_all);
    if (_filter == _Filter.fav) {
      l = l.where((t) => t.isFavorite).toList();
    } else if (_filter == _Filter.recent) {
      l = l.where((t) => t.lastPlayed != null).toList()
        ..sort((a, b) => b.lastPlayed!.compareTo(a.lastPlayed!));
      if (l.length > 20) l = l.sublist(0, 20);
    }
    if (_query.isNotEmpty) {
      l = l.where((t) => t.title.toLowerCase().contains(_query.toLowerCase())).toList();
    }
    return l;
  }

  Future<void> _upload() async {
    try {
      final res = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [..._audioExt, ..._videoExt],
      );
      if (res.isEmpty) return;
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory(p.join(base.path, 'media'));
      if (!await dir.exists()) await dir.create(recursive: true);
      var added = 0;
      var duplicates = 0;
      for (final f in res) {
        if (f.path == null) continue;
        final size = await File(f.path!).length();
        final title = p.basenameWithoutExtension(f.name);
        // Aynı dosya iki kez yüklenmesin
        if (await Db.instance.trackExists(Auth.userId!, title, size)) {
          duplicates++;
          continue;
        }
        final ext = p.extension(f.name).replaceFirst('.', '').toLowerCase();
        final isVideo = _videoExt.contains(ext);
        final stamp = DateTime.now().microsecondsSinceEpoch;
        final dest = p.join(dir.path, '${stamp}_${f.name}');
        await File(f.path!).copy(dest); // uygulamanın kendi hafızasına kopyalanır -> internetsiz çalışır

        // Etiketlerden sanatçı adı ve albüm kapağı
        String? artist;
        String? coverPath;
        if (!isVideo) {
          try {
            final meta = await Future.sync(() => readMetadata(File(dest), getImage: true));
            final a = meta.artist?.trim();
            if (a != null && a.isNotEmpty) artist = a;
            if (meta.pictures.isNotEmpty) {
              final cover = File(p.join(dir.path, '${stamp}_cover.jpg'));
              await cover.writeAsBytes(meta.pictures.first.bytes);
              coverPath = cover.path;
            }
          } catch (_) {
            // Etiket yoksa veya okunamıyorsa sorun değil, varsayılan görünüm kullanılır.
          }
        }

        await Db.instance.insertTrack(
          Auth.userId!,
          Track(
            title: title,
            artist: artist,
            path: dest,
            isVideo: isVideo,
            addedAt: DateTime.now().millisecondsSinceEpoch,
            fileSize: size,
            coverPath: coverPath,
          ),
        );
        added++;
      }
      if (!mounted) return;
      if (duplicates > 0 && added == 0) {
        showMsg(context, duplicates == 1 ? 'Bu dosya zaten yüklü' : '$duplicates dosya zaten yüklü');
      } else if (duplicates > 0) {
        showMsg(context, '$added dosya yüklendi, $duplicates tanesi zaten vardı');
      } else if (added > 0) {
        showMsg(context, '$added dosya yüklendi');
      }
    } catch (e) {
      if (mounted) showMsg(context, 'Dosya yüklenirken hata oluştu');
    }
  }

  Future<bool> _confirmDelete(Track t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Silinsin mi?'),
        content: Text('"${t.title}" kalıcı olarak silinecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok == true) {
      await PlayerService.instance.stopIfPlaying(t.id!);
      await Db.instance.deleteTrack(t);
      if (mounted) showMsg(context, 'Silindi');
    }
    return false; // liste veritabanı değişince kendiliğinden yenilenir
  }

  Future<void> _open(List<Track> list, int i) async {
    final t = list[i];
    if (!await trackFileOk(context, t)) return; // dosya telefondan silinmişse uyar
    if (!mounted) return;
    if (t.isVideo) {
      PlayerService.instance.player.pause();
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoScreen(track: t)));
    } else {
      final audio = list.where((e) => !e.isVideo).toList();
      PlayerService.instance.playQueue(audio, audio.indexWhere((e) => e.id == t.id));
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PlayerScreen()));
    }
  }

  Future<void> _addToPlaylist(Track t) async {
    final lists = await Db.instance.playlists(Auth.userId!);
    if (!mounted) return;
    if (lists.isEmpty) {
      showMsg(context, 'Önce "Listeler" sekmesinden bir çalma listesi oluştur');
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Listeye ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
            for (final l in lists)
              ListTile(
                leading: const Icon(Icons.queue_music_rounded),
                title: Text(l.name),
                onTap: () async {
                  await Db.instance.addToPlaylist(l.id, t.id!);
                  if (c.mounted) Navigator.pop(c);
                  if (mounted) showMsg(context, '"${l.name}" listesine eklendi');
                },
              ),
          ],
        ),
      ),
    );
  }

  String get _emptyText {
    if (_query.isNotEmpty) return 'Aramaya uygun sonuç yok.';
    switch (_filter) {
      case _Filter.fav:
        return 'Henüz favorin yok.\nBir parçanın yanındaki kalbe dokun.';
      case _Filter.recent:
        return 'Henüz çalınan parça yok.';
      case _Filter.all:
        return 'Henüz dosya yok.\nSağ alttan ses veya video yükle.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kütüphane'),
        actions: [
          IconButton(
            tooltip: dark ? 'Açık tema' : 'Koyu tema',
            icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            onPressed: ThemeController.instance.toggle,
          ),
          IconButton(
            tooltip: 'Çıkış',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await PlayerService.instance.reset(); // çıkışta oynatıcıyı sıfırla
              Auth.logout();
              if (!context.mounted) return;
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _upload,
        icon: const Icon(Icons.upload_rounded),
        label: const Text('Yükle'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: const InputDecoration(hintText: 'Ara...', prefixIcon: Icon(Icons.search_rounded)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<_Filter>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: _Filter.all, label: Text('Tümü')),
                        ButtonSegment(value: _Filter.fav, label: Text('Favoriler')),
                        ButtonSegment(value: _Filter.recent, label: Text('Son çalınan')),
                      ],
                      selected: {_filter},
                      onSelectionChanged: (s) => setState(() => _filter = s.first),
                    ),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _filter == _Filter.fav ? Icons.favorite_border_rounded : Icons.library_music_outlined,
                                size: 72,
                                color: subtle(context, 0.3),
                              ),
                              const SizedBox(height: 12),
                              Text(_emptyText, textAlign: TextAlign.center, style: TextStyle(color: subtle(context, 0.6))),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 90),
                          itemCount: list.length,
                          itemBuilder: (_, i) {
                            final t = list[i];
                            return Dismissible(
                              key: ValueKey(t.id),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) => _confirmDelete(t),
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                color: Colors.redAccent.withValues(alpha: 0.7),
                                child: const Icon(Icons.delete_rounded, color: Colors.white),
                              ),
                              child: ListTile(
                                leading: CoverArt(track: t, size: 48, radius: 14),
                                title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text(t.isVideo ? 'Video' : (t.artist ?? 'Ses')),
                                onTap: () => _open(list, i),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: t.isFavorite ? 'Favoriden çıkar' : 'Favorilere ekle',
                                      icon: Icon(
                                        t.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                        color: t.isFavorite ? Colors.pinkAccent : subtle(context, 0.6),
                                      ),
                                      onPressed: () => Db.instance.setFavorite(t.id!, !t.isFavorite),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (v) {
                                        if (v == 'list') _addToPlaylist(t);
                                        if (v == 'del') _confirmDelete(t);
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(value: 'list', child: Text('Listeye ekle')),
                                        PopupMenuItem(value: 'del', child: Text('Sil')),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
