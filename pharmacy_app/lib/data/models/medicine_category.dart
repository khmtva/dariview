import 'package:flutter/material.dart';

/// Маппинг названий категорий UI → MongoDB
const Map<String, String> categoryMapping = {
  'Простуда': 'flu',
  'Общая': 'general',
  'Сердце': 'heart',
  'Витамины': 'vitamins',
  'Пищеварение': 'digestion',
  'Аллергия': 'allergy',
  'Жар': 'fever',
  'Температура': 'fever',
  'Обезболивающие': 'painkillers',
};

/// Модель категории лекарств
class MedicineCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final int productCount;
  final List<dynamic> medicines;

  const MedicineCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.productCount = 0,
    this.medicines = const [],
  });

  /// Получить категорию для MongoDB из UI названия
  String get mongoCategory => categoryMapping[name] ?? name.toLowerCase();

  factory MedicineCategory.fromJson(Map<String, dynamic> json) {
    return MedicineCategory(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      icon: IconData(
        json['icon'] ?? Icons.category.codePoint,
        fontFamily: 'MaterialIcons',
      ),
      color: Color(int.parse(json['color'] ?? 'FF4A90E2', radix: 16)),
      productCount: json['productCount'] ?? 0,
      medicines: json['medicines'] ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon': icon.codePoint,
      'color': color.value.toRadixString(16),
      'productCount': productCount,
      'medicines': medicines,
    };
  }
}
