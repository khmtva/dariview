import 'package:equatable/equatable.dart';

/// Сущность лекарства
/// Содержит основную информацию о лекарственном средстве
class Medicine extends Equatable {
  final String id;
  final String name;
  final String description;
  final String manufacturer;
  final double price;
  final String? imageUrl;
  final List<String> activeSubstances;
  final bool prescriptionRequired;
  final String? dosage;
  final String? contraindications;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Medicine({
    required this.id,
    required this.name,
    required this.description,
    required this.manufacturer,
    required this.price,
    this.imageUrl,
    this.activeSubstances = const [],
    this.prescriptionRequired = false,
    this.dosage,
    this.contraindications,
    this.createdAt,
    this.updatedAt,
  });

  /// Создает копию Medicine с измененными полями
  Medicine copyWith({
    String? id,
    String? name,
    String? description,
    String? manufacturer,
    double? price,
    String? imageUrl,
    List<String>? activeSubstances,
    bool? prescriptionRequired,
    String? dosage,
    String? contraindications,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      manufacturer: manufacturer ?? this.manufacturer,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      activeSubstances: activeSubstances ?? this.activeSubstances,
      prescriptionRequired: prescriptionRequired ?? this.prescriptionRequired,
      dosage: dosage ?? this.dosage,
      contraindications: contraindications ?? this.contraindications,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Проверяет, является ли лекарство рецептурным
  bool get isPrescriptionRequired => prescriptionRequired;

  /// Проверяет, есть ли у лекарства изображение
  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  /// Проверяет, есть ли у лекарства активные вещества
  bool get hasActiveSubstances => activeSubstances.isNotEmpty;

  /// Форматирует цену для отображения
  String get formattedPrice => '\$${price.toStringAsFixed(2)}';

  /// Возвращает короткое описание (до 100 символов)
  String get shortDescription {
    if (description.length <= 100) return description;
    return '${description.substring(0, 97)}...';
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        manufacturer,
        price,
        imageUrl,
        activeSubstances,
        prescriptionRequired,
        dosage,
        contraindications,
        createdAt,
        updatedAt,
      ];

  @override
  String toString() {
    return 'Medicine('
        'id: $id, '
        'name: $name, '
        'manufacturer: $manufacturer, '
        'price: $price, '
        'prescriptionRequired: $prescriptionRequired'
        ')';
  }
}
