/// Модель аптеки
class Pharmacy {
  final String id;
  final String name;
  final String address;
  final String distance;
  final String workingHours;
  final bool hasProduct;
  final double? latitude;
  final double? longitude;
  final String? phone;
  final double? rating;

  const Pharmacy({
    required this.id,
    required this.name,
    required this.address,
    required this.distance,
    required this.workingHours,
    this.hasProduct = false,
    this.latitude,
    this.longitude,
    this.phone,
    this.rating,
  });

  factory Pharmacy.fromJson(Map<String, dynamic> json) {
    return Pharmacy(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      address: json['address'] ?? '',
      distance: json['distance'] ?? '',
      workingHours: json['workingHours'] ?? json['working_hours'] ?? '',
      hasProduct: json['hasProduct'] ?? json['has_product'] ?? false,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      phone: json['phone'],
      rating: (json['rating'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'distance': distance,
      'workingHours': workingHours,
      'hasProduct': hasProduct,
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone,
      'rating': rating,
    };
  }

  /// Открыта ли сейчас (упрощенная проверка)
  bool get isOpenNow {
    // TODO: Реализовать парсинг workingHours
    return true;
  }
}
