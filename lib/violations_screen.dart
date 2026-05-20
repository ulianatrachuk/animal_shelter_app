import 'package:flutter/material.dart';
import 'auth_storage.dart';
import 'api_config.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ViolationsScreen extends StatefulWidget {
  const ViolationsScreen({super.key});

  @override
  State<ViolationsScreen> createState() => _ViolationsScreenState();
}

class _ViolationsScreenState extends State<ViolationsScreen> {
  Map<String, dynamic>? profile;
  bool isLoading = true;

  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);
  static const Color warningRed = Color(0xFFD96B6B);

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final profileId = await AuthStorage.getProfileId();

    if (profileId == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/users/$profileId/'),
      );

      if (response.statusCode == 200) {
        setState(() {
          profile = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (_) {
      setState(() => isLoading = false);
    }
  }

  String getStatusText(int missedCount, bool isBlocked) {
    if (isBlocked) return 'Профіль заблоковано';
    if (missedCount == 0) return 'Порушень немає';
    if (missedCount == 1) return 'Перше попередження';
    if (missedCount == 2) return 'Останнє попередження';
    return 'Очікується блокування';
  }

  Widget divider() {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 12),
      color: accentBlue.withOpacity(0.18),
    );
  }

  Widget infoRow({
    required String title,
    required String value,
    Color valueColor = textDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: textDark,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Widget progressBar(int missedCount) {
    final safeCount = missedCount.clamp(0, 3);
    final progress = safeCount / 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Рівень порушень',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 14,
            backgroundColor: cardWhite,
            color: safeCount >= 2 ? warningRed : accentBlue,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '$safeCount з 3 порушень',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textMuted,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final missedCount = profile?['missed_walks_count'] ?? 0;
    final isBlocked = profile?['is_blocked'] ?? false;
    final blockReason = profile?['block_reason'] ?? '';

    final statusColor = isBlocked || missedCount >= 2 ? warningRed : textDark;

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: textDark),
        title: const Text(
          'Порушення',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : profile == null
            ? const Center(
                child: Text(
                  'Не вдалося завантажити дані',
                  style: TextStyle(fontSize: 16, color: textDark),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Статус відповідальності волонтера',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: textDark,
                            ),
                          ),

                          const SizedBox(height: 18),

                          progressBar(missedCount),

                          divider(),

                          infoRow(
                            title: 'Пропущені прогулянки',
                            value: '$missedCount / 3',
                          ),

                          divider(),

                          infoRow(
                            title: 'Статус',
                            value: getStatusText(missedCount, isBlocked),
                            valueColor: statusColor,
                          ),

                          if (blockReason.toString().isNotEmpty) ...[
                            divider(),
                            Text(
                              'Причина:',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              blockReason,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.4,
                                color: textDark,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
