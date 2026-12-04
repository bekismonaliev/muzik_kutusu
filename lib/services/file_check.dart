import 'dart:io';
import 'package:flutter/material.dart';
import '../models.dart';
import 'database_helper.dart';

/// Parçanın dosyası telefonda hâlâ var mı kontrol eder.
/// Yoksa çökmek yerine uyarı gösterir ve kaydı kaldırma seçeneği sunar.
Future<bool> trackFileOk(BuildContext context, Track t) async {
  if (await File(t.path).exists()) return true;
  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${t.title}" dosyası bulunamadı'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(label: 'Kaldır', onPressed: () => Db.instance.deleteTrack(t)),
        ),
      );
  }
  return false;
}
