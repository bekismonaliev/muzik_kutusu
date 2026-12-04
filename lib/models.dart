class Track {
  final int? id;
  final String title;
  final String? artist;
  final String path;
  final bool isVideo;
  final int addedAt;
  final bool isFavorite;
  final int? lastPlayed;
  final int fileSize;
  final String? coverPath;

  Track({
    this.id,
    required this.title,
    this.artist,
    required this.path,
    required this.isVideo,
    required this.addedAt,
    this.isFavorite = false,
    this.lastPlayed,
    this.fileSize = 0,
    this.coverPath,
  });

  factory Track.fromMap(Map<String, Object?> m) => Track(
        id: m['id'] as int,
        title: m['title'] as String,
        artist: m['artist'] as String?,
        path: m['path'] as String,
        isVideo: (m['is_video'] as int) == 1,
        addedAt: m['added_at'] as int,
        isFavorite: ((m['is_favorite'] as int?) ?? 0) == 1,
        lastPlayed: m['last_played'] as int?,
        fileSize: (m['file_size'] as int?) ?? 0,
        coverPath: m['cover_path'] as String?,
      );

  Track copyWith({bool? isFavorite}) => Track(
        id: id,
        title: title,
        artist: artist,
        path: path,
        isVideo: isVideo,
        addedAt: addedAt,
        isFavorite: isFavorite ?? this.isFavorite,
        lastPlayed: lastPlayed,
        fileSize: fileSize,
        coverPath: coverPath,
      );
}

class Playlist {
  final int id;
  final String name;
  final int count;
  Playlist({required this.id, required this.name, required this.count});
}
