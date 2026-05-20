import 'package:flutter/material.dart';
import 'auth_storage.dart';
import 'notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  final NotificationService notificationService = NotificationService();

  int? profileId;
  bool isLoading = true;
  List notifications = [];

  @override
  void initState() {
    super.initState();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    final savedId = await AuthStorage.getProfileId();

    if (savedId == null) {
      setState(() => isLoading = false);
      return;
    }

    profileId = savedId;

    try {
      final data = await notificationService.getNotifications(savedId);

      if (!mounted) return;

      setState(() {
        notifications = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    }
  }

  String formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '';

    final date = DateTime.tryParse(dateString);
    if (date == null) return '';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  Future<void> openNotification(Map notification) async {
    final id = notification['id'];

    if (id != null && notification['is_read'] == false) {
      await notificationService.markAsRead(id);
      await loadNotifications();
    }
  }

  Widget notificationItem(Map notification) {
    final title = notification['title'] ?? 'Сповіщення';
    final message = notification['message'] ?? '';
    final date = formatDate(
      notification['created_at'] ??
          notification['created'] ??
          notification['date'],
    );

    final bool isRead = notification['is_read'] == true;

    return InkWell(
      onTap: () => openNotification(notification),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 88),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: isRead ? FontWeight.w600 : FontWeight.w800,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.35,
                      color: textMuted,
                    ),
                  ),
                ],
              ),
            ),

            Positioned(
              right: 0,
              top: 0,
              child: Text(
                date,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget divider() {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 18),
      color: accentBlue.withOpacity(0.18),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        title: const Text(
          'Сповіщення',
          style: TextStyle(color: textDark, fontWeight: FontWeight.w700),
        ),
        backgroundColor: pageBg,
        elevation: 0,
        iconTheme: const IconThemeData(color: textDark),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : notifications.isEmpty
            ? const Center(
                child: Text(
                  'Сповіщень поки немає',
                  style: TextStyle(fontSize: 16, color: textMuted),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: softBlue.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: accentBlue.withOpacity(0.18)),
                  ),
                  child: ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: notifications.length,
                    separatorBuilder: (context, index) => divider(),
                    itemBuilder: (context, index) {
                      return notificationItem(notifications[index] as Map);
                    },
                  ),
                ),
              ),
      ),
    );
  }
}
