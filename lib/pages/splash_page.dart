// lib/pages/splash_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'login_page.dart';
import 'main_screen.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  final storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    checkLogin();
  }

  Future<void> checkLogin() async {
    final token = await storage.read(key: 'authToken');
    final rememberMe = await storage.read(key: 'rememberMe');

    await Future.delayed(const Duration(seconds: 2));

    Widget nextPage;
    if (token == null) {
      nextPage = const LoginPage();
    } else if (rememberMe == 'true') {
      nextPage = const MainScreen();
    } else {
      nextPage = const LoginPage();
    }

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => nextPage),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Very large icon/logo above the text
            Image.asset(
              'assets/images/protectly.png',
              height: 120, // Very large size
              width: 120,
            ),
            const SizedBox(height: 25),

            // "Protectly" text - slightly smaller
            const Text(
              "Protectly",
              style: TextStyle(
                fontSize: 34, // Slightly smaller than before (was 40)
                fontWeight: FontWeight.w800,
                color: Colors.black,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),

            // "Stay safe, Stay connected" Text
            const Text(
              'Stay safe, Stay connected',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF666666),
              ),
            ),
            const SizedBox(height: 60),

            // Loading indicator
            const CircularProgressIndicator(
              color: Color(0xFF4A7FF7),
              strokeWidth: 2.5,
            ),
          ],
        ),
      ),
    );
  }
}