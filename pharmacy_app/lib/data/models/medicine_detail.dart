import 'package:flutter/material.dart';

class MedicineDetail {
  final String id;
  final String name;
  final String activeIngredient;
  final String form;
  final String dosage;
  final String manufacturer;
  final String country;
  final String description;
  final double rating;
  final int reviewCount;
  final bool isPrescription;
  final bool inStock;
  final String imageUrl;
  final double price;
  final double? oldPrice;

  const MedicineDetail({
    required this.id,
    required this.name,
    required this.activeIngredient,
    required this.form,
    required this.dosage,
    required this.manufacturer,
    required this.country,
    required this.description,
    required this.rating,
    required this.reviewCount,
    required this.isPrescription,
    required this.inStock,
    required this.imageUrl,
    required this.price,
    this.oldPrice,
  });
}
