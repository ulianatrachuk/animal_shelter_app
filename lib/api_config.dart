class ApiConfig {
  // 🔹 DEFAULT (буде використано, якщо не передати dart-define)
  static const String _defaultHost = '30.30.30.157:8000';

  // 🔹 Можна перевизначити при запуску:
  // flutter run --dart-define=API_HOST=30.30.30.157:8000
  static const String host = String.fromEnvironment(
    'API_HOST',
    defaultValue: _defaultHost,
  );

  // 🔹 Базовий URL
  static String get baseUrl => 'http://$host';

  // 🔹 API endpoints (щоб не писати вручну всюди)
  static String animals() => '$baseUrl/api/animals/';
  static String animal(int id) => '$baseUrl/api/animals/$id/';

  static String profile(int id) => '$baseUrl/api/users/$id/';
  static String updateProfile(int id) => '$baseUrl/api/users/$id/update/';

  static String chatMessages(int profileId) =>
      '$baseUrl/api/chat/messages/$profileId/';

  static String walks() => '$baseUrl/api/walks/';
}
