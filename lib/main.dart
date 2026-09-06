import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Registers a persistent background audio/media-notification session so
    // audio playback — including a video switched into "listen as audio"
    // mode — survives the screen locking or the app moving to the background.
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.utilityapp.audio',
      androidNotificationChannelName: 'Utility App playback',
      androidNotificationOngoing: true,
    );
  } catch (e) {
    // Background-audio setup failing (rare, but possible on some OEM ROMs)
    // shouldn't block the app from starting — playback just won't survive
    // being backgrounded in that case, foreground playback still works.
    debugPrint('JustAudioBackground init failed: $e');
  }

  runApp(const UtilityApp());
}

class UtilityApp extends StatelessWidget {
  const UtilityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ethiopian Utility App',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}