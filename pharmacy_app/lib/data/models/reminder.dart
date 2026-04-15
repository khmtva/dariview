/// Модель напоминания о приеме лекарства
class Reminder {
  final String id;
  final String productName;
  final String dosage;
  final List<String> times;
  final DateTime startDate;
  final DateTime? endDate;
  final bool active;

  const Reminder({
    required this.id,
    required this.productName,
    required this.dosage,
    required this.times,
    required this.startDate,
    this.endDate,
    this.active = true,
  });

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'] ?? '',
      productName: json['productName'] ?? json['product_name'] ?? '',
      dosage: json['dosage'] ?? '',
      times: List<String>.from(json['times'] ?? []),
      startDate: DateTime.parse(
        json['startDate'] ??
            json['start_date'] ??
            DateTime.now().toIso8601String(),
      ),
      endDate: json['endDate'] != null || json['end_date'] != null
          ? DateTime.parse(json['endDate'] ?? json['end_date'])
          : null,
      active: json['active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productName': productName,
      'dosage': dosage,
      'times': times,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'active': active,
    };
  }

  /// Форматированное время приема
  String get formattedTimes => times.join(', ');

  /// Проверка активности на сегодня
  bool get isActiveToday {
    final now = DateTime.now();
    if (!active) return false;
    if (now.isBefore(startDate)) return false;
    if (endDate != null && now.isAfter(endDate!)) return false;
    return true;
  }
}
