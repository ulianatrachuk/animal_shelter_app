import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class AnalyticsService {
  Future<Map<String, dynamic>> getAnalytics(int profileId) async {
    final response = await http
        .get(
          Uri.parse(
            '${ApiConfig.baseUrl}/api/analytics/me/?volunteer_id=$profileId',
          ),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      return json.decode(response.body) as Map<String, dynamic>;
    }

    throw Exception('Не вдалося завантажити аналітику');
  }
}
