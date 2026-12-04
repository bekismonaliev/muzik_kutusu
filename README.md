# Müzik Kutusu (Flutter)

## Kurulum
```bash
flutter create --org com.ornek --project-name muzik_kutusu .   # android/ ve ios/ klasörlerini üretir (lib ve pubspec'i EZMEZ)
flutter pub get
flutter run
```
> `flutter create .` komutu mevcut `lib/` ve `pubspec.yaml` dosyalarını silmez; sorarsa üzerine yazmayın.

## Android (android/app/build.gradle -> defaultConfig)
`minSdkVersion 21` (Flutter 3.22+ ise `minSdk = 21` veya `flutter.minSdkVersion` yeterli).

## iOS (ios/Runner/Info.plist içine ekle)
```xml
<key>UIBackgroundModes</key>
<array><string>audio</string></array>
<key>NSMicrophoneUsageDescription</key>
<string>Medya dosyalarını oynatmak için gereklidir.</string>
```
iOS için `ios/Podfile` içinde `platform :ios, '12.0'` olmalı.

## Ödev şartları eşleşmesi
| Şart | Uygulamada |
|---|---|
| Ses/video yükleme | Kütüphane > Yükle (file_picker, dosya uygulama hafızasına kopyalanır) |
| Listeleme | Kütüphane ekranı + arama |
| Çalma listesi | Listeler sekmesi, detay ekranı |
| Tek tek çalma | Parçaya dokun (ses: PlayerScreen, video: VideoScreen) |
| Silme | Sola kaydır veya ⋮ menüsü > Sil (onay penceresi) |
| İnternetsiz | Hiçbir ağ isteği yok, dosyalar yerelde |
| Telefon hafızası | SQLite (sqflite) + uygulama belgeler klasörü |
| Şifreli giriş | Tuzlu + 5000 tur SHA-256 hash, düz şifre saklanmaz |
| Derste işlenmeyen özellik | Animasyonlu ekolayzer (CustomPainter), uyku zamanlayıcısı, karıştır/tekrarla, mini oynatıcı |
| Sayfa geçişleri | Android: Zoom, iOS: Cupertino kaydırma (theme.dart > pageTransitionsTheme) |
