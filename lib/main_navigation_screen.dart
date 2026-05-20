import 'package:flutter/material.dart';
import 'dogs_screen.dart';
import 'walks_screen.dart';
import 'profile_screen.dart';
import 'analytics_screen.dart';
import 'analytics_service.dart';
import 'chat_screen.dart';
import 'auth_storage.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int selectedIndex = 0;

  final List<Widget> screens = const [
    HomeScreen(),
    DogsScreen(),
    WalksScreen(),
    ChatScreen(),
    ProfileScreen(),
  ];

  void onItemTapped(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: screens[selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFFFFFFFF),
        selectedItemColor: const Color(0xFF567C8D),
        unselectedItemColor: const Color(0xFF2F4156).withOpacity(0.55),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Головна'),
          BottomNavigationBarItem(icon: Icon(Icons.pets), label: 'Собаки'),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Прогулянки',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Чат',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Профіль'),
        ],
      ),
    );
  }
}

//// ================= HOME =================

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 650
                ? 540.0
                : constraints.maxWidth;

            return Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxWidth),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionCard(
                              title: 'Нагадування',
                              icon: Icons.notifications_none,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: cardWhite,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: accentBlue.withOpacity(0.18),
                                  ),
                                ),
                                child: const Text(
                                  'Перед прогулянкою ознайомтесь з особливостями тварини',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17,
                                    height: 1.35,
                                    color: textDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            _sectionCard(
                              title: 'Важливо',
                              icon: Icons.info_outline,
                              child: const Column(
                                children: [
                                  HomeInfoTile(
                                    text:
                                        'Характер тварини формується на основі відгуків волонтерів',
                                  ),
                                  SizedBox(height: 10),
                                  HomeInfoTile(
                                    text:
                                        'Оцінки допомагають іншим волонтерам краще підготуватись до прогулянки',
                                  ),
                                  SizedBox(height: 10),
                                  HomeInfoTile(
                                    text:
                                        'Чим більше прогулянок — тим точніший профіль тварини',
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            _sectionCard(
                              title: 'Аналітика',
                              icon: Icons.analytics_outlined,
                              child: const HomeAnalyticsPreview(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: softBlue.withOpacity(0.55),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 21, color: accentBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class HomeAnalyticsPreview extends StatefulWidget {
  const HomeAnalyticsPreview({super.key});

  @override
  State<HomeAnalyticsPreview> createState() => _HomeAnalyticsPreviewState();
}

class _HomeAnalyticsPreviewState extends State<HomeAnalyticsPreview> {
  final AnalyticsService _analyticsService = AnalyticsService();

  bool isLoading = true;
  String? errorText;
  Map<String, dynamic>? analytics;

  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  @override
  void initState() {
    super.initState();
    loadAnalytics();
  }

  Future<void> loadAnalytics() async {
    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final profileId = await AuthStorage.getProfileId();

      if (profileId == null) {
        throw Exception('Профіль користувача не знайдено');
      }

      final result = await _analyticsService.getAnalytics(profileId);

      setState(() {
        analytics = result;
      });
    } catch (e) {
      setState(() {
        errorText = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorText != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accentBlue.withOpacity(0.18)),
        ),
        child: Text(
          errorText!,
          style: const TextStyle(fontSize: 14, color: textMuted, height: 1.35),
        ),
      );
    }

    final summary = analytics?['summary'] as Map<String, dynamic>? ?? {};

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AnalyticsScreen()),
        );
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accentBlue.withOpacity(0.18)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Короткий перегляд статистики',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${summary['total_walks'] ?? 0} прогулянок • '
                    '${summary['unique_animals'] ?? 0} песиків',
                    style: const TextStyle(
                      fontSize: 14,
                      color: textMuted,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'За тиждень: +${summary['weekly_walks'] ?? 0} прогулянок • '
                    '+${summary['weekly_unique_animals'] ?? 0} нових знайомств',
                    style: const TextStyle(
                      fontSize: 13,
                      color: textMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: softBlue.withOpacity(0.7),
                shape: BoxShape.circle,
                border: Border.all(color: accentBlue.withOpacity(0.18)),
              ),
              child: const Icon(Icons.arrow_forward, color: textDark),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeInfoTile extends StatelessWidget {
  final String text;

  const HomeInfoTile({super.key, required this.text});

  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color textDark = Color(0xFF2F4156);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15.5,
          height: 1.35,
          color: textDark,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
