import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'auth_storage.dart';
import 'start_screen.dart';
import 'edit_profile_screen.dart';
import 'preferences_screen.dart';
import 'notifications_screen.dart';
import 'api_config.dart';
import 'violations_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color pageBg = Color(0xFFFFFFFF);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);
  static const Color logoutBg = Color(0xFFFFFFFF);
  static const Color logoutText = Color(0xFFD96B6B);

  Map<String, dynamic>? profile;
  bool isLoading = true;
  int? profileId;
  bool _popupShown = false;
  int unreadNotificationsCount = 0;

  @override
  void initState() {
    super.initState();
    loadProfileIdAndFetch();
  }

  Future<void> loadProfileIdAndFetch() async {
    final savedProfileId = await AuthStorage.getProfileId();

    if (savedProfileId == null) {
      setState(() => isLoading = false);
      return;
    }

    profileId = savedProfileId;
    await fetchProfile();
  }

  Future<void> loadUnreadNotificationsCount() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/notifications/$profileId/'),
      );

      if (response.statusCode != 200) return;

      final List data = jsonDecode(response.body);

      final count = data.where((n) => n['is_read'] == false).length;

      if (!mounted) return;

      setState(() {
        unreadNotificationsCount = count;
      });
    } catch (_) {}
  }

  Future<void> checkNotificationsPopup() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/notifications/$profileId/'),
      );

      if (response.statusCode != 200) return;

      final List data = jsonDecode(response.body);
      final unread = data.where((n) => n['is_read'] == false).toList();

      if (unread.isEmpty || _popupShown) return;

      _popupShown = true;

      final latest = unread.first;
      final isAdoption = latest['title'] == "Рекомендація щодо усиновлення";

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Row(
            children: [
              if (isAdoption) const Text("❤️ ", style: TextStyle(fontSize: 20)),
              Expanded(child: Text(latest['title'] ?? 'Повідомлення')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(latest['message'] ?? ''),
              if (isAdoption) ...[
                const SizedBox(height: 12),
                const Text(
                  "Цей песик вже знайомий вам 💛",
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await http.patch(
                  Uri.parse(
                    '${ApiConfig.baseUrl}/api/notifications/${latest['id']}/read/',
                  ),
                );

                if (!mounted) return;

                Navigator.pop(context);

                // 🔴 оновлюємо бейдж
                loadUnreadNotificationsCount();
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (_) {}
  }

  Future<void> fetchProfile() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['is_blocked'] == true) {
          await AuthStorage.clearLogin();

          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data['block_reason'] ?? 'Ваш профіль заблоковано'),
            ),
          );

          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const StartScreen()),
            (route) => false,
          );

          return;
        }

        if (!mounted) return;

        setState(() {
          profile = data;
          isLoading = false;
        });
        await checkNotificationsPopup();
        await loadUnreadNotificationsCount();
      } else if (response.statusCode == 403) {
        await AuthStorage.clearLogin();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ваш профіль заблоковано. Зверніться до адміністратора.',
            ),
          ),
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const StartScreen()),
          (route) => false,
        );
      } else {
        throw Exception('Не вдалося завантажити профіль');
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  int calculateAge(String? birthDate) {
    if (birthDate == null || birthDate.isEmpty) return 0;

    final birth = DateTime.tryParse(birthDate);
    if (birth == null) return 0;

    final now = DateTime.now();
    int age = now.year - birth.year;

    if (now.month < birth.month ||
        (now.month == birth.month && now.day < birth.day)) {
      age--;
    }

    return age;
  }

  List<String> getEnabledPreferences() {
    if (profile == null || profile!['preferences'] == null) return [];

    final prefs = profile!['preferences'] as List;

    return prefs
        .where((pref) => pref['is_enabled'] == true)
        .map<String>((pref) => pref['criterion_name'] ?? '')
        .where((name) => name.isNotEmpty && name != 'null')
        .toList();
  }

  Widget profilePhotoWidget() {
    final photoUrl = profile?['profile_photo_url'];

    return Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        color: cardWhite,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: (photoUrl != null && photoUrl.toString().isNotEmpty)
          ? Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.account_box_outlined,
                  size: 66,
                  color: Colors.black54,
                );
              },
            )
          : const Icon(
              Icons.account_box_outlined,
              size: 66,
              color: Colors.black54,
            ),
    );
  }

  Widget _thinDivider() {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: accentBlue.withOpacity(0.18),
    );
  }

  Widget statRow({
    required String leftText,
    required String rightText,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              leftText,
              style: const TextStyle(
                fontSize: 16,
                height: 1.3,
                color: textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // 👉 ПРАВА ЧАСТИНА
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                rightText,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                  height: 1.2,
                ),
              ),

              if (action != null) ...[const SizedBox(height: 6), action],
            ],
          ),
        ],
      ),
    );
  }

  Widget statsBlock() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: softBlue.withOpacity(0.55),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          statRow(
            leftText: 'Кількість прогулянок',
            rightText: '${profile!['walks_count'] ?? 0}',
          ),
          _thinDivider(),
          statRow(
            leftText: 'Найбільша кількість\nпрогулянок з',
            rightText:
                (profile!['favorite_dog'] == null ||
                    profile!['favorite_dog'].toString().isEmpty)
                ? 'Немає\nданих'
                : profile!['favorite_dog'],
          ),
          _thinDivider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: Text(
                        'Порушення',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.3,
                          color: textDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    Text(
                      '${profile!['missed_walks_count'] ?? 0} / 3',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    height: 28,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ViolationsScreen(),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cardWhite,
                        foregroundColor: accentBlue,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: accentBlue.withOpacity(0.25)),
                        ),
                      ),
                      child: const Text(
                        'Переглянути',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget preferenceTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentBlue.withOpacity(0.18)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14.5,
          color: textDark,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget preferencesBlock() {
    final preferences = getEnabledPreferences();

    return InkWell(
      onTap: () async {
        final updated = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PreferencesScreen()),
        );

        if (updated == true) {
          fetchProfile();
        }
      },
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: softBlue,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: preferences.isEmpty
            ? const Text(
                'Заповніть поле з критеріями',
                style: TextStyle(fontSize: 16, color: textMuted),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Я можу працювати з',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: preferences
                        .map((pref) => preferenceTag(pref))
                        .toList(),
                  ),
                ],
              ),
      ),
    );
  }

  Widget profileHeader() {
    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications, color: textDark),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                );

                loadUnreadNotificationsCount();
              },
            ),

            if (unreadNotificationsCount > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Text(
                    unreadNotificationsCount > 9
                        ? '9+'
                        : '$unreadNotificationsCount',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),

        const Spacer(),

        const Text(
          'Профіль',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
        ),

        const Spacer(),

        InkWell(
          onTap: () async {
            final updated = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EditProfileScreen()),
            );

            if (updated == true) {
              fetchProfile();
            }
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: softBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.edit, size: 20, color: textDark),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 600
                ? 500.0
                : constraints.maxWidth;

            if (isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (profile == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Профіль не знайдено',
                      style: TextStyle(fontSize: 16, color: textDark),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: fetchProfile,
                      child: const Text('Оновити'),
                    ),
                  ],
                ),
              );
            }

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          profileHeader(),

                          const SizedBox(height: 22),

                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              profilePhotoWidget(),
                              const SizedBox(width: 18),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile!['first_name'] ?? '',
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '${calculateAge(profile!['birth_date'])} років',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          statsBlock(),

                          const SizedBox(height: 14),

                          preferencesBlock(),

                          const SizedBox(height: 10),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () async {
                                await AuthStorage.clearLogin();

                                if (!mounted) return;

                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const StartScreen(),
                                  ),
                                  (route) => false,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: logoutBg,
                                foregroundColor: logoutText,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 17,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: const Text(
                                'Вийти з акаунту',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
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
}
