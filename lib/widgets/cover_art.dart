import 'dart:io';
import 'package:flutter/material.dart';
import '../models.dart';
import '../theme.dart';

/// Albüm kapağı; yoksa degrade zemin üzerinde simge gösterir.
class CoverArt extends StatelessWidget {
  final Track track;
  final double size;
  final double radius;
  const CoverArt({super.key, required this.track, this.size = 48, this.radius = 14});

  Widget _fallback() => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: track.isVideo ? const [Color(0xFFEC4899), kPrimary] : const [kPrimary, kAccent],
          ),
        ),
        child: Icon(track.isVideo ? Icons.movie_rounded : Icons.music_note_rounded,
            size: size * 0.5, color: Colors.white),
      );

  @override
  Widget build(BuildContext context) {
    final cp = track.coverPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: cp == null
            ? _fallback()
            : Image.file(
                File(cp),
                fit: BoxFit.cover,
                cacheWidth: (size * 3).round(),
                errorBuilder: (_, __, ___) => _fallback(),
              ),
      ),
    );
  }
}
