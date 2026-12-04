import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models.dart';
import 'database_helper.dart';

enum LoopType { off, all, one }

class PlayerService extends ChangeNotifier {
  PlayerService._() {
    player.currentIndexStream.listen(_onIndex);
    player.playerStateStream.listen((_) => notifyListeners());
    player.playbackEventStream.listen((_) {}, onError: (Object e, StackTrace st) => _onError());
  }
  static final PlayerService instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();
  List<Track> queue = [];
  int index = -1;
  bool shuffle = false;
  LoopType repeat = LoopType.off;
  double speed = 1.0;
  String? error;
  bool _loading = false;

  Timer? _sleep;
  DateTime? sleepEnd;

  Track? get current => (index >= 0 && index < queue.length) ? queue[index] : null;

  AudioSource _source(Track t) => AudioSource.uri(
        Uri.file(t.path),
        // Bildirim / kilit ekranında görünen bilgiler
        tag: MediaItem(
          id: '${t.id}',
          title: t.title,
          artist: t.artist,
          artUri: t.coverPath != null ? Uri.file(t.coverPath!) : null,
        ),
      );

  LoopMode _mode(LoopType t) =>
      t == LoopType.one ? LoopMode.one : (t == LoopType.all ? LoopMode.all : LoopMode.off);

  Future<void> playQueue(List<Track> q, int i) async {
    if (q.isEmpty || i < 0 || i >= q.length) return;
    queue = List.of(q);
    index = i;
    error = null;
    _loading = true;
    notifyListeners();
    try {
      final sources = queue.map(_source).toList();
      await player.setAudioSources(
        sources,
        initialIndex: i,
        initialPosition: Duration.zero,
      );
      await player.setLoopMode(_mode(repeat));
      await player.setShuffleModeEnabled(shuffle);
      await player.setSpeed(speed);
      player.play();
      _markCurrent();
    } catch (e) {
      error = 'Dosya çalınamadı';
    }
    _loading = false;
    notifyListeners();
  }

  void _markCurrent() {
    final id = current?.id;
    if (id != null) Db.instance.markPlayed(id); // "Son çalınanlar" için
  }

  void _onIndex(int? i) {
    if (_loading || i == null || i == index || i < 0 || i >= queue.length) return;
    index = i;
    error = null;
    _markCurrent();
    notifyListeners();
  }

  void _onError() {
    if (_loading) return;
    error = 'Bu dosya çalınamadı';
    notifyListeners();
    if (player.hasNext) player.seekToNext(); // bozuk dosyayı atla
  }

  Future<void> next() async {
    if (queue.isEmpty) return;
    final ended = player.processingState == ProcessingState.completed;
    if (player.hasNext) {
      await player.seekToNext();
    } else {
      await player.seek(Duration.zero, index: 0);
    }
    if (ended && !player.playing) player.play();
  }

  Future<void> previous() async {
    if (queue.isEmpty) return;
    if (player.position > const Duration(seconds: 3)) {
      await player.seek(Duration.zero);
      return;
    }
    if (player.hasPrevious) {
      await player.seekToPrevious();
    } else {
      await player.seek(Duration.zero, index: queue.length - 1);
    }
  }

  void togglePlay() => player.playing ? player.pause() : player.play();

  void toggleShuffle() {
    shuffle = !shuffle;
    player.setShuffleModeEnabled(shuffle);
    notifyListeners();
  }

  void cycleRepeat() {
    repeat = LoopType.values[(repeat.index + 1) % 3];
    player.setLoopMode(_mode(repeat));
    notifyListeners();
  }

  void setSpeed(double s) {
    speed = s;
    player.setSpeed(s);
    notifyListeners();
  }

  Future<void> toggleFavorite() async {
    final t = current;
    if (t == null || t.id == null) return;
    final nv = !t.isFavorite;
    await Db.instance.setFavorite(t.id!, nv);
    queue[index] = t.copyWith(isFavorite: nv);
    notifyListeners();
  }

  /// Uyku zamanlayıcısı: süre dolunca müzik otomatik durur.
  void setSleep(Duration? d) {
    _sleep?.cancel();
    if (d == null) {
      sleepEnd = null;
    } else {
      sleepEnd = DateTime.now().add(d);
      _sleep = Timer(d, () {
        player.pause();
        sleepEnd = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  /// Çıkış yapınca oynatıcıyı tamamen sıfırlar.
  Future<void> reset() async {
    setSleep(null);
    try {
      await player.stop();
    } catch (_) {}
    queue = [];
    index = -1;
    error = null;
    notifyListeners();
  }

  Future<void> stopIfPlaying(int trackId) async {
    if (current?.id == trackId) await reset();
  }
}
