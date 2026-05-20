import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'start_screen.dart';
import 'main_navigation_screen.dart';
import 'auth_storage.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;

  int playCount = 0;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.asset('assets/intro.mp4')
      ..initialize().then((_) {
        setState(() {});

        _controller.play();

        _controller.addListener(() async {
          if (_controller.value.position >= _controller.value.duration &&
              !_controller.value.isPlaying) {
            playCount++;

            if (playCount < 2) {
              await _controller.seekTo(Duration.zero);
              await _controller.play();
            } else {
              openNextScreen();
            }
          }
        });
      });
  }

  Future<void> openNextScreen() async {
    final loggedIn = await AuthStorage.isLoggedIn();

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, __, ___) =>
            loggedIn ? const MainNavigationScreen() : const StartScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EFE8),
      body: Center(
        child: _controller.value.isInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
