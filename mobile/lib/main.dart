import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/home_screen.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.instance.load();
  runApp(const SeeForMeApp());
}

class SeeForMeApp extends StatelessWidget {
  const SeeForMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Баптау өзгерген сайын (тіл, қаріп, шрифт, контраст) бүкіл қосымша қайта сызылады
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        final s = AppSettings.instance;
        return MaterialApp(
          title: 'Közqaras',
          debugShowCheckedModeBanner: false,
          theme: s.highContrast ? _contrastTheme(s.fontFamily) : _normalTheme(s.fontFamily),
          // Қаріп өлшемін бүкіл қосымшаға қолданамыз
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(s.textScale)),
              child: child!,
            );
          },
          home: const HomeScreen(),
        );
      },
    );
  }
}

TextTheme _font(String family, TextTheme base) =>
    family == 'system' ? base : GoogleFonts.getTextTheme(family, base);

ThemeData _normalTheme(String family) {
  const blue = Color(0xFF1558B0);
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: blue),
    scaffoldBackgroundColor: const Color(0xFFFAFCFF),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFFAFCFF),
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
  );
  return base.copyWith(textTheme: _font(family, base.textTheme));
}

// Көру қабілеті нашар адамдарға арналған қара-сары жоғары контраст
ThemeData _contrastTheme(String family) {
  const yellow = Color(0xFFFFD400);
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: yellow, onPrimary: Colors.black,
      secondary: yellow, onSecondary: Colors.black,
      surface: Colors.black, onSurface: Colors.white,
      error: Color(0xFFFF5A6E),
    ),
    scaffoldBackgroundColor: Colors.black,
    appBarTheme: const AppBarTheme(backgroundColor: Colors.black, foregroundColor: yellow, centerTitle: false),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: yellow,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: yellow,
        side: const BorderSide(color: yellow, width: 2),
      ),
    ),
  );
  return base.copyWith(textTheme: _font(family, base.textTheme));
}
