import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models.dart';

/// Telefon hafızasında (SQLite) bilgi tutan veritabanı katmanı.
/// Sürüm 1: temel tablolar
/// Sürüm 2: artist, is_favorite, last_played, file_size, position
/// Sürüm 3: cover_path (albüm kapağı)
class Db {
  Db._();
  static final Db instance = Db._();
  Database? _db;

  /// Veri değiştiğinde ekranları yenilemek için.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);
  void _bump() => changes.value++;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'muzik_kutusu.db'),
      version: 3,
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE users(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          username TEXT UNIQUE NOT NULL,
          salt TEXT NOT NULL,
          hash TEXT NOT NULL)''');
        await d.execute('''CREATE TABLE tracks(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          title TEXT NOT NULL,
          artist TEXT,
          path TEXT NOT NULL,
          is_video INTEGER NOT NULL,
          added_at INTEGER NOT NULL,
          is_favorite INTEGER NOT NULL DEFAULT 0,
          last_played INTEGER,
          file_size INTEGER NOT NULL DEFAULT 0,
          cover_path TEXT)''');
        await d.execute('''CREATE TABLE playlists(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          name TEXT NOT NULL)''');
        await d.execute('''CREATE TABLE playlist_tracks(
          playlist_id INTEGER NOT NULL,
          track_id INTEGER NOT NULL,
          position INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY(playlist_id, track_id))''');
      },
      // Eski veriler silinmeden yeni sürüme taşınır.
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) {
          await d.execute('ALTER TABLE tracks ADD COLUMN artist TEXT');
          await d.execute('ALTER TABLE tracks ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0');
          await d.execute('ALTER TABLE tracks ADD COLUMN last_played INTEGER');
          await d.execute('ALTER TABLE tracks ADD COLUMN file_size INTEGER NOT NULL DEFAULT 0');
          await d.execute('ALTER TABLE playlist_tracks ADD COLUMN position INTEGER NOT NULL DEFAULT 0');
        }
        if (oldV < 3) {
          await d.execute('ALTER TABLE tracks ADD COLUMN cover_path TEXT');
        }
      },
    );
  }

  // ---- Kullanıcılar ----
  Future<Map<String, Object?>?> userByName(String name) async {
    final d = await db;
    final r = await d.query('users', where: 'username = ?', whereArgs: [name]);
    return r.isEmpty ? null : r.first;
  }

  Future<int> insertUser(String name, String salt, String hash) async {
    final d = await db;
    return d.insert('users', {'username': name, 'salt': salt, 'hash': hash});
  }

  // ---- Parçalar ----
  Future<List<Track>> tracks(int userId) async {
    final d = await db;
    final r = await d.query('tracks', where: 'user_id = ?', whereArgs: [userId], orderBy: 'added_at DESC');
    return r.map(Track.fromMap).toList();
  }

  /// Aynı ad ve aynı boyutta dosya daha önce yüklenmiş mi?
  Future<bool> trackExists(int userId, String title, int fileSize) async {
    final d = await db;
    final r = await d.query(
      'tracks',
      columns: ['id'],
      where: 'user_id = ? AND title = ? AND file_size = ?',
      whereArgs: [userId, title, fileSize],
      limit: 1,
    );
    return r.isNotEmpty;
  }

  Future<void> insertTrack(int userId, Track t) async {
    final d = await db;
    await d.insert('tracks', {
      'user_id': userId,
      'title': t.title,
      'artist': t.artist,
      'path': t.path,
      'is_video': t.isVideo ? 1 : 0,
      'added_at': t.addedAt,
      'is_favorite': t.isFavorite ? 1 : 0,
      'last_played': t.lastPlayed,
      'file_size': t.fileSize,
      'cover_path': t.coverPath,
    });
    _bump();
  }

  Future<void> setFavorite(int trackId, bool fav) async {
    final d = await db;
    await d.update('tracks', {'is_favorite': fav ? 1 : 0}, where: 'id = ?', whereArgs: [trackId]);
    _bump();
  }

  Future<void> markPlayed(int trackId) async {
    final d = await db;
    await d.update('tracks', {'last_played': DateTime.now().millisecondsSinceEpoch},
        where: 'id = ?', whereArgs: [trackId]);
    _bump();
  }

  Future<void> deleteTrack(Track t) async {
    final d = await db;
    await d.delete('playlist_tracks', where: 'track_id = ?', whereArgs: [t.id]);
    await d.delete('tracks', where: 'id = ?', whereArgs: [t.id]);
    for (final path in [t.path, t.coverPath]) {
      if (path == null) continue;
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    _bump();
  }

  // ---- Çalma listeleri ----
  Future<List<Playlist>> playlists(int userId) async {
    final d = await db;
    final r = await d.rawQuery('''SELECT p.id, p.name,
        (SELECT COUNT(*) FROM playlist_tracks pt WHERE pt.playlist_id = p.id) AS cnt
        FROM playlists p WHERE p.user_id = ? ORDER BY p.id DESC''', [userId]);
    return r.map((m) => Playlist(id: m['id'] as int, name: m['name'] as String, count: m['cnt'] as int)).toList();
  }

  Future<void> createPlaylist(int userId, String name) async {
    final d = await db;
    await d.insert('playlists', {'user_id': userId, 'name': name});
    _bump();
  }

  Future<void> deletePlaylist(int id) async {
    final d = await db;
    await d.delete('playlist_tracks', where: 'playlist_id = ?', whereArgs: [id]);
    await d.delete('playlists', where: 'id = ?', whereArgs: [id]);
    _bump();
  }

  Future<List<Track>> playlistTracks(int playlistId) async {
    final d = await db;
    final r = await d.rawQuery('''SELECT t.* FROM tracks t
        JOIN playlist_tracks pt ON pt.track_id = t.id
        WHERE pt.playlist_id = ? ORDER BY pt.position, t.title COLLATE NOCASE''', [playlistId]);
    return r.map(Track.fromMap).toList();
  }

  Future<void> addToPlaylist(int playlistId, int trackId) async {
    final d = await db;
    final r = await d.rawQuery(
        'SELECT COALESCE(MAX(position), -1) + 1 AS next FROM playlist_tracks WHERE playlist_id = ?', [playlistId]);
    final next = (r.first['next'] as int?) ?? 0;
    await d.insert(
      'playlist_tracks',
      {'playlist_id': playlistId, 'track_id': trackId, 'position': next},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    _bump();
  }

  Future<void> removeFromPlaylist(int playlistId, int trackId) async {
    final d = await db;
    await d.delete('playlist_tracks',
        where: 'playlist_id = ? AND track_id = ?', whereArgs: [playlistId, trackId]);
    _bump();
  }

  /// Sürükle-bırak sonrası yeni sırayı kaydeder.
  Future<void> reorderPlaylist(int playlistId, List<int> trackIdsInOrder) async {
    final d = await db;
    final batch = d.batch();
    for (var i = 0; i < trackIdsInOrder.length; i++) {
      batch.update('playlist_tracks', {'position': i},
          where: 'playlist_id = ? AND track_id = ?', whereArgs: [playlistId, trackIdsInOrder[i]]);
    }
    await batch.commit(noResult: true);
    _bump();
  }
}
