import 'package:equatable/equatable.dart';
import '../../core/constants/app_constants.dart';

/// Сущность лекарства (соответствует Product интерфейсу)
/// Содержит основную информацию о лекарственном средстве
class Medicine extends Equatable {
  final String id;
  final String name;
  final String description;
  final String manufacturer;
  final String country;
  final double price;
  final double? oldPrice;
  final String? imageUrl;
  final String activeIngredient;
  final String dosage;
  final String form;
  final String category;
  final double rating;
  final int reviewCount;
  final bool inStock;
  final bool isPrescription;
  final List<String> activeSubstances;
  final List<String>? categories;
  final List<String>? symptoms;
  final bool prescriptionRequired;
  final String? contraindications;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // New fields matching MongoDB schema
  final int stock;
  final List<String> analogs;
  final List<String> ageGroups;
  final List<String> indications;
  final String? pharmacologicalGroup;
  final String? imageFit;

  const Medicine({
    required this.id,
    required this.name,
    required this.description,
    required this.manufacturer,
    this.country = '',
    required this.price,
    this.oldPrice,
    this.imageUrl,
    this.activeIngredient = '',
    this.dosage = '',
    this.form = '',
    this.category = '',
    this.rating = 0.0,
    this.reviewCount = 0,
    this.inStock = true,
    this.isPrescription = false,
    this.activeSubstances = const [],
    this.categories,
    this.symptoms,
    this.prescriptionRequired = false,
    this.contraindications,
    this.createdAt,
    this.updatedAt,
    this.stock = 0,
    this.analogs = const [],
    this.ageGroups = const [],
    this.indications = const [],
    this.pharmacologicalGroup,
    this.imageFit = 'contain',
  });

  /// Создает копию Medicine с измененными полями
  Medicine copyWith({
    String? id,
    String? name,
    String? description,
    String? manufacturer,
    String? country,
    double? price,
    double? oldPrice,
    String? imageUrl,
    String? activeIngredient,
    String? dosage,
    String? form,
    String? category,
    double? rating,
    int? reviewCount,
    bool? inStock,
    bool? isPrescription,
    List<String>? activeSubstances,
    List<String>? categories,
    List<String>? symptoms,
    bool? prescriptionRequired,
    String? contraindications,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? stock,
    List<String>? analogs,
    List<String>? ageGroups,
    List<String>? indications,
    String? pharmacologicalGroup,
    String? imageFit,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      manufacturer: manufacturer ?? this.manufacturer,
      country: country ?? this.country,
      price: price ?? this.price,
      oldPrice: oldPrice ?? this.oldPrice,
      imageUrl: imageUrl ?? this.imageUrl,
      activeIngredient: activeIngredient ?? this.activeIngredient,
      dosage: dosage ?? this.dosage,
      form: form ?? this.form,
      category: category ?? this.category,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      inStock: inStock ?? this.inStock,
      isPrescription: isPrescription ?? this.isPrescription,
      activeSubstances: activeSubstances ?? this.activeSubstances,
      categories: categories ?? this.categories,
      symptoms: symptoms ?? this.symptoms,
      prescriptionRequired: prescriptionRequired ?? this.prescriptionRequired,
      contraindications: contraindications ?? this.contraindications,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      stock: stock ?? this.stock,
      analogs: analogs ?? this.analogs,
      ageGroups: ageGroups ?? this.ageGroups,
      indications: indications ?? this.indications,
      pharmacologicalGroup: pharmacologicalGroup ?? this.pharmacologicalGroup,
      imageFit: imageFit ?? this.imageFit,
    );
  }

  /// Фабричный метод из JSON
  factory Medicine.fromJson(Map<String, dynamic> json) {
    String? parsedImageUrl = json['imageUrl'] ?? json['image_url'];
    if (parsedImageUrl != null && parsedImageUrl.isNotEmpty && !parsedImageUrl.startsWith('http')) {
      parsedImageUrl = '${AppConstants.imageBaseUrl}$parsedImageUrl';
    }

    return Medicine(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      manufacturer: json['manufacturer'] ?? '',
      country: json['country'] ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      oldPrice: (json['oldPrice'] as num?)?.toDouble(),
      imageUrl: parsedImageUrl,
      activeIngredient:
          json['activeIngredient'] ?? json['active_ingredient'] ?? '',
      dosage: json['dosage'] ?? '',
      form: json['form'] ?? '',
      category: json['category'] ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['reviewCount'] ?? json['review_count'] ?? 0,
      inStock: json['inStock'] ?? json['in_stock'] ?? true,
      isPrescription:
          json['isPrescription'] ?? json['is_prescription'] ?? false,
      activeSubstances: List<String>.from(
        json['activeSubstances'] ?? json['active_substances'] ?? [],
      ),
      categories: json['categories'] != null
          ? List<String>.from(json['categories'])
          : null,
      symptoms: json['symptoms'] != null
          ? List<String>.from(json['symptoms'])
          : null,
      prescriptionRequired:
          json['prescriptionRequired'] ??
          json['prescription_required'] ??
          false,
      contraindications: json['contraindications'] ?? json['contraindications'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
      stock: json['stock'] ?? 0,
      analogs: List<String>.from(json['analogs'] ?? []),
      ageGroups: List<String>.from(json['age_groups'] ?? []),
      indications: List<String>.from(json['indications'] ?? []),
      pharmacologicalGroup: json['pharmacological_group'],
      imageFit: json['image_fit'] ?? 'contain',
    );
  }

  /// Конвертация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'manufacturer': manufacturer,
      'country': country,
      'price': price,
      'oldPrice': oldPrice,
      'imageUrl': imageUrl,
      'activeIngredient': activeIngredient,
      'dosage': dosage,
      'form': form,
      'category': category,
      'rating': rating,
      'reviewCount': reviewCount,
      'inStock': inStock,
      'isPrescription': isPrescription,
      'activeSubstances': activeSubstances,
      'categories': categories,
      'symptoms': symptoms,
      'prescriptionRequired': prescriptionRequired,
      'contraindications': contraindications,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'stock': stock,
      'analogs': analogs,
      'age_groups': ageGroups,
      'indications': indications,
      'pharmacological_group': pharmacologicalGroup,
      'image_fit': imageFit,
    };
  }

  /// Проверяет, является ли лекарство рецептурным
  bool get isPrescriptionRequired => prescriptionRequired || isPrescription;

  /// Проверяет, есть ли у лекарства изображение
  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  /// Проверяет, есть ли у лекарства активные вещества
  bool get hasActiveSubstances =>
      activeSubstances.isNotEmpty || activeIngredient.isNotEmpty;

  /// Форматирует цену для отображения
  String get formattedPrice => '${price.toStringAsFixed(0)} ₸';

  /// Возвращает скидку в процентах
  int? get discountPercent {
    if (oldPrice == null || oldPrice! <= price) return null;
    return ((1 - price / oldPrice!) * 100).round();
  }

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
    country,
    price,
    oldPrice,
    imageUrl,
    activeIngredient,
    dosage,
    form,
    category,
    rating,
    reviewCount,
    inStock,
    isPrescription,
    activeSubstances,
    categories,
    symptoms,
    prescriptionRequired,
    contraindications,
    createdAt,
    updatedAt,
    stock,
    analogs,
    ageGroups,
    indications,
    pharmacologicalGroup,
    imageFit,
  ];

  @override
  String toString() {
    return 'Medicine('
        'id: $id, '
        'name: $name, '
        'manufacturer: $manufacturer, '
        'price: $price, '
        'category: $category, '
        'prescriptionRequired: $prescriptionRequired, '
        'stock: $stock, '
        'analogs: ${analogs.length}'
        ')';
  }
}
