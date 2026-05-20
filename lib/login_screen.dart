import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'main_navigation_screen.dart';
import 'auth_storage.dart';
import 'api_config.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailOrPhoneController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;

  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  @override
  void dispose() {
    emailOrPhoneController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  InputDecoration inputDecoration({required String label, Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,

      labelStyle: const TextStyle(
        color: textMuted,
        fontWeight: FontWeight.w600,
      ),

      filled: true,
      fillColor: cardWhite,

      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),

      suffixIcon: suffixIcon,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide(color: accentBlue.withOpacity(0.16)),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide(color: accentBlue.withOpacity(0.16)),
      ),

      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(22)),
        borderSide: BorderSide(color: accentBlue, width: 1.6),
      ),
    );
  }

  Future<void> loginUser() async {
    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/users/login/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email_or_phone': emailOrPhoneController.text.trim(),
          'password': passwordController.text,
        }),
      );

      final data = jsonDecode(response.body);

      setState(() => isLoading = false);

      if (response.statusCode == 200) {
        await AuthStorage.saveLogin(data['profile_id']);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: accentBlue,
            content: Text('Вітаю, ${data["full_name"]}'),
          ),
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade400,
            content: Text(data.toString()),
          ),
        );
      }
    } catch (e) {
      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade400,
          content: Text('Помилка: $e'),
        ),
      );
    }
  }

  void showForgotPasswordDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: cardWhite,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),

          title: const Text(
            'Відновлення пароля',
            style: TextStyle(color: textDark, fontWeight: FontWeight.w800),
          ),

          content: const Text(
            'Якщо Ви забули пароль, зверніться до адміністратора притулку. '
            'Адміністратор допоможе відновити доступ до Вашого профілю.',
            style: TextStyle(color: textMuted, height: 1.4, fontSize: 15),
          ),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Зрозуміло',
                style: TextStyle(
                  color: accentBlue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,

      appBar: AppBar(
        backgroundColor: pageBg,
        elevation: 0,
        iconTheme: const IconThemeData(color: textDark),
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 600
                ? 430.0
                : constraints.maxWidth;

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),

                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),

                      const Text(
                        'Вхід',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          color: textDark,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        'Увійдіть у свій профіль волонтера',
                        style: TextStyle(
                          fontSize: 15.5,
                          color: textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 34),

                      TextField(
                        controller: emailOrPhoneController,
                        style: const TextStyle(color: textDark),

                        decoration: inputDecoration(
                          label: 'Email / номер телефону',
                        ),
                      ),

                      const SizedBox(height: 18),

                      TextField(
                        controller: passwordController,
                        obscureText: obscurePassword,
                        style: const TextStyle(color: textDark),

                        decoration: inputDecoration(
                          label: 'Пароль',

                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: textMuted,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 8),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: showForgotPasswordDialog,

                          child: const Text(
                            'Забули пароль?',
                            style: TextStyle(
                              fontSize: 14.5,
                              color: textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: double.infinity,
                        height: 58,

                        child: ElevatedButton(
                          onPressed: isLoading ? null : loginUser,

                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentBlue,
                            foregroundColor: cardWhite,
                            elevation: 0,

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),

                          child: isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: cardWhite,
                                  ),
                                )
                              : const Text(
                                  'Увійти',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 26),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
