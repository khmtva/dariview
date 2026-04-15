enum ReminderFrequency { daily, weekly, monthly, custom }

enum FamilyMember { self, mother, father, child, other }

class MedicineReminder {
  final String id;
  final String medicineName;
  final String dosage;
  final List<String> times;
  final String startDate;
  final String endDate;
  final bool isActive;
  final String familyMember;
  final ReminderFrequency frequency;
  final List<int>? customDays; // Для custom frequency (дни недели)
  final int completedDoses; // Количество принятых доз сегодня

  MedicineReminder({
    required this.id,
    required this.medicineName,
    required this.dosage,
    required this.times,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    required this.familyMember,
    this.frequency = ReminderFrequency.daily,
    this.customDays,
    this.completedDoses = 0,
  });

  MedicineReminder copyWith({
    String? id,
    String? medicineName,
    String? dosage,
    List<String>? times,
    String? startDate,
    String? endDate,
    bool? isActive,
    String? familyMember,
    ReminderFrequency? frequency,
    List<int>? customDays,
    int? completedDoses,
  }) {
    return MedicineReminder(
      id: id ?? this.id,
      medicineName: medicineName ?? this.medicineName,
      dosage: dosage ?? this.dosage,
      times: times ?? this.times,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      familyMember: familyMember ?? this.familyMember,
      frequency: frequency ?? this.frequency,
      customDays: customDays ?? this.customDays,
      completedDoses: completedDoses ?? this.completedDoses,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'medicineName': medicineName,
      'dosage': dosage,
      'times': times,
      'startDate': startDate,
      'endDate': endDate,
      'isActive': isActive,
      'familyMember': familyMember,
      'frequency': frequency.name,
      'customDays': customDays,
      'completedDoses': completedDoses,
    };
  }

  factory MedicineReminder.fromJson(Map<String, dynamic> json) {
    return MedicineReminder(
      id: json['id'] as String,
      medicineName: json['medicineName'] as String,
      dosage: json['dosage'] as String,
      times: (json['times'] as List<dynamic>).cast<String>(),
      startDate: json['startDate'] as String,
      endDate: json['endDate'] as String,
      isActive: json['isActive'] as bool,
      familyMember: json['familyMember'] as String,
      frequency: ReminderFrequency.values.firstWhere(
        (e) => e.name == json['frequency'],
        orElse: () => ReminderFrequency.daily,
      ),
      customDays: json['customDays'] != null
          ? (json['customDays'] as List<dynamic>).cast<int>()
          : null,
      completedDoses: json['completedDoses'] as int? ?? 0,
    );
  }

  String get frequencyText {
    switch (frequency) {
      case ReminderFrequency.daily:
        return 'Ежедневно';
      case ReminderFrequency.weekly:
        return 'Еженедельно';
      case ReminderFrequency.monthly:
        return 'Ежемесячно';
      case ReminderFrequency.custom:
        return 'По дням недели';
    }
  }

  String get familyMemberText {
    switch (familyMember) {
      case 'self':
        return 'Я';
      case 'mother':
        return 'Мама';
      case 'father':
        return 'Папа';
      case 'child':
        return 'Ребенок';
      default:
        return familyMember;
    }
  }
}
