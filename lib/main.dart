import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'com.example.ksongs.channel.audio',
        androidNotificationChannelName: 'Reprodução Ksongs',
        androidNotificationOngoing: true,
      ).timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('Aviso na inicialização do background audio: $e');
    }
  }

  runApp(const KsongsApp());
}

class KsongsApp extends StatelessWidget {
  const KsongsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ksongs',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF1DB954),
          secondary: Color(0xFF1DB954),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
