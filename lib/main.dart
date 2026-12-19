import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/surf_repository.dart';

void main() {
  runApp(const InfoOmbakApp());
}

class InfoOmbakApp extends StatelessWidget {
  const InfoOmbakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Info Ombak untuk Surfing',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.light,
      ),
      home: HomeScreen(repository: SurfRepository()),
    );
  }
}
