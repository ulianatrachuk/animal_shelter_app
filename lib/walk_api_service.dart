import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class WalkApiService {
  static String get host => ApiConfig.host;
  static String get baseUrl => ApiConfig.walks();

  Future<List<dynamic>> getWalks({
    required int profileId,
    String? status,
  }) async {
    final url = Uri.parse(
      '${baseUrl}?volunteer=$profileId${status != null && status.isNotEmpty ? '&status=$status' : ''}',
    );

    final response = await http.get(url).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      if (decoded is List) return decoded;
      throw Exception('Невірний формат списку прогулянок');
    }

    throw Exception(
      'Не вдалося завантажити прогулянки: ${response.statusCode}',
    );
  }

  Future<Map<String, dynamic>> getWalkDetail(int walkId) async {
    final response = await http
        .get(Uri.parse('$baseUrl$walkId/'))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw Exception('Не вдалося отримати деталі прогулянки');
  }

  Future<Map<String, dynamic>> startWalk(int walkId) async {
    final response = await http
        .post(Uri.parse('$baseUrl$walkId/start/'))
        .timeout(const Duration(seconds: 15));

    final decoded = response.body.isNotEmpty ? json.decode(response.body) : {};

    if (response.statusCode == 200) {
      return decoded;
    }

    throw Exception(_extractErrorMessage(decoded));
  }

  Future<Map<String, dynamic>> completeWalk({
    required int walkId,
    required int finalActivityScore,
    required int overallImpression,
    String unexpectedSituationsComment = '',
    String characterMatchComment = '',
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl$walkId/complete/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'final_activity_score': finalActivityScore,
            'overall_impression': overallImpression,
            'unexpected_situations_comment': unexpectedSituationsComment,
            'character_match_comment': characterMatchComment,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final decoded = response.body.isNotEmpty ? json.decode(response.body) : {};

    if (response.statusCode == 200) {
      return decoded;
    }

    throw Exception(_extractErrorMessage(decoded));
  }

  Future<List<Map<String, dynamic>>> getAvailableAnimals(String date) async {
    final url = Uri.parse('${baseUrl}available-animals/?date=$date');

    final response = await http.get(url).timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);

      if (decoded is List) {
        return decoded.map<Map<String, dynamic>>((item) {
          return {
            'id': item['id'],
            'name': item['name'] ?? 'Без імені',
            'breed': item['breed'] ?? '',
          };
        }).toList();
      }

      throw Exception('Невірний формат відповіді для available animals');
    }

    throw Exception(
      'Не вдалося отримати доступних тварин: ${response.statusCode}',
    );
  }

  Future<Map<String, dynamic>> getDogDetail(int dogId) async {
    final response = await http
        .get(Uri.parse(ApiConfig.animal(dogId)))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    throw Exception('Не вдалося завантажити профіль песика');
  }

  Future<Map<String, dynamic>> createWalk({
    required int volunteerId,
    required int animalId,
    required String plannedDate,
    required String plannedStartTime,
    required int durationMinutes,
  }) async {
    final response = await http
        .post(
          Uri.parse('${baseUrl}create/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'volunteer': volunteerId,
            'animal': animalId,
            'planned_date': plannedDate,
            'planned_start_time': plannedStartTime,
            'duration_minutes': durationMinutes,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final decoded = response.body.isNotEmpty ? json.decode(response.body) : {};

    if (response.statusCode == 201 || response.statusCode == 200) {
      return decoded;
    }

    throw Exception(_extractErrorMessage(decoded));
  }

  String _extractErrorMessage(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final messages = <String>[];

      decoded.forEach((key, value) {
        if (value is List) {
          messages.add('$key: ${value.join(", ")}');
        } else {
          messages.add('$key: $value');
        }
      });

      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    }

    return 'Сталася помилка';
  }
}
