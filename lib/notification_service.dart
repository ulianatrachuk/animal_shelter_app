import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class NotificationService {
  Future<List<dynamic>> getNotifications(int profileId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/notifications/$profileId/'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Не вдалося завантажити повідомлення');
  }

  Future<void> markAsRead(int notificationId) async {
    await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/api/notifications/$notificationId/read/'),
    );
  }
}
