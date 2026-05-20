import 'package:flutter/material.dart';
import 'splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color accentBlue = Color(0xFF567C8D);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Animal Shelter',
      theme: ThemeData(
        scaffoldBackgroundColor: pageBg,

        appBarTheme: const AppBarTheme(
          backgroundColor: pageBg,
          elevation: 0,
          foregroundColor: Colors.black,
        ),

        colorScheme: ColorScheme.fromSeed(seedColor: accentBlue),

        useMaterial3: true,
      ),

      home: const SplashScreen(),
    );
  }
}
