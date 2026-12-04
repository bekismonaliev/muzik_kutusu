import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Arka planda çalma + kilit ekranı/bildirim kontrolleri
  try {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.ornek.muzik_kutusu.audio',
      androidNotificationChannelName: 'Müzik Kutusu',
      androidNotificationOngoing: true,
    );
  } catch (_) {}
  await ThemeController.instance.load();
  runApp(const MuzikKutusuApp());
}

class MuzikKutusuApp extends StatelessWidget {
  const MuzikKutusuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance.mode,
      builder: (_, mode, __) => MaterialApp(
        title: 'Müzik Kutusu',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: mode,
        home: const LoginScreen(),
      ),
    );
  }
}
