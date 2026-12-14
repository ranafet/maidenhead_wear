import 'package:flutter/material.dart';

import 'screens/map_home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaidenheadWearApp());
}

class MaidenheadWearApp extends StatelessWidget {
  const MaidenheadWearApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Maidenhead Wear',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF48B9E8),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF09131B),
    ),
    home: const MapHomeScreen(),
  );
}
