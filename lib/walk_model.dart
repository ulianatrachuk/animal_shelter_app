import 'dart:convert';

List<WalkModel> walkModelFromJson(String str) =>
    List<WalkModel>.from(json.decode(str).map((x) => WalkModel.fromJson(x)));

class WalkModel {
  final int id;
  final String animalName;
  final String volunteerName;
  final String date;
  final String time;
  final String duration;
  final String status;

  WalkModel({
    required this.id,
    required this.animalName,
    required this.volunteerName,
    required this.date,
    required this.time,
    required this.duration,
    required this.status,
  });

  factory WalkModel.fromJson(Map<String, dynamic> json) {
    final plannedDate = json['planned_date']?.toString();
    final plannedTime = json['planned_start_time']?.toString();

    return WalkModel(
      id: json['id'] ?? 0,

      /// 🔥 беремо готові поля
      animalName: json['animal_name'] ?? 'Без імені',
      volunteerName: json['volunteer_name'] ?? 'Невідомий',

      /// дата
      date: plannedDate != null ? _formatDate(plannedDate) : '-',

      /// час
      time: plannedTime != null ? plannedTime.substring(0, 5) : '-',

      /// тривалість
      duration: json['duration_display'] ?? '-',

      /// статус
      status: _mapStatus(json['status']?.toString() ?? ''),
    );
  }

  static String _formatDate(String raw) {
    final parts = raw.split('-');
    if (parts.length == 3) {
      return '${parts[2]}.${parts[1]}.${parts[0]}';
    }
    return raw;
  }

  static String _mapStatus(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return 'Активна';
      case 'planned':
        return 'Запланована';
      case 'completed':
        return 'Завершена';
      default:
        return 'Невідомо';
    }
  }
}
