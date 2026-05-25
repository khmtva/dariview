/// UI-модель лекарства для отображения на экране
import '../../core/constants/app_constants.dart';

class MedicineUiModel {
  final String id;
  final String name;
  final String manufacturer;
  final String country;
  final double? price;
  final double? oldPrice;
  final int stock;
  final String? description;
  final String? imageUrl;
  final String imageFit;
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
  final List<String>? analogs;
  final bool prescriptionRequired;
  final String? contraindications;
  final String? analogReason;
  final int? analogScore;
  final double? limitRetailPrice;

  const MedicineUiModel({
    required this.id,
    required this.name,
    required this.manufacturer,
    this.country = '',
    this.price,
    this.oldPrice,
    this.stock = 0,
    this.description,
    this.imageUrl,
    this.imageFit = 'contain',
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
    this.analogs,
    this.prescriptionRequired = false,
    this.contraindications,
    this.analogReason,
    this.analogScore,
    this.limitRetailPrice,
  });

  factory MedicineUiModel.fromJson(Map<String, dynamic> json) {
    final priceValue = json['price'];
    double? price;

    if (priceValue is num) {
      price = priceValue.toDouble();
    } else if (priceValue is String) {
      price = double.tryParse(priceValue);
    }

    final oldPriceValue = json['oldPrice'] ?? json['old_price'];
    double? oldPrice;
    if (oldPriceValue is num) {
      oldPrice = oldPriceValue.toDouble();
    } else if (oldPriceValue is String) {
      oldPrice = double.tryParse(oldPriceValue);
    }

    final stockValue = json['stock'];
    int stock = 0;
    if (stockValue is int) {
      stock = stockValue;
    } else if (stockValue is String) {
      stock = int.tryParse(stockValue) ?? 0;
    }

    final activeSubstancesList = json['active_substances'] ?? json['activeSubstances'];
    List<String> activeSubstances = [];
    if (activeSubstancesList is List) {
      activeSubstances = activeSubstancesList.whereType<String>().toList();
    }

    final analogsList = json['analogs'];
    List<String>? analogs;
    if (analogsList is List) {
      analogs = analogsList.whereType<String>().toList();
    }

    final categoriesList = json['categories'];
    List<String>? categories;
    if (categoriesList is List) {
      categories = categoriesList.whereType<String>().toList();
    }

    final symptomsList = json['symptoms'];
    List<String>? symptoms;
    if (symptomsList is List) {
      symptoms = symptomsList.whereType<String>().toList();
    }

    String? parsedImageUrl = json['image_url'] ?? json['imageUrl'] as String?;
    if (parsedImageUrl != null && parsedImageUrl.isNotEmpty && !parsedImageUrl.startsWith('http')) {
      parsedImageUrl = '${AppConstants.imageBaseUrl}$parsedImageUrl';
    }

    return MedicineUiModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '') as String,
      manufacturer: (json['manufacturer'] ?? '') as String,
      country: (json['country'] ?? '') as String,
      price: price,
      oldPrice: oldPrice,
      stock: stock,
      description: json['description'] as String?,
      imageUrl: parsedImageUrl,
      imageFit: (json['image_fit'] ?? json['imageFit'] as String?) ?? 'contain',
      activeIngredient: json['active_ingredient'] ?? json['activeIngredient'] ?? '',
      dosage: json['dosage'] ?? '',
      form: json['form'] ?? '',
      category: json['category'] ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['review_count'] ?? json['reviewCount'] ?? 0,
      inStock: json['in_stock'] ?? json['inStock'] ?? true,
      isPrescription: json['is_prescription'] ?? json['isPrescription'] ?? false,
      activeSubstances: activeSubstances,
      categories: categories,
      symptoms: symptoms,
      analogs: analogs,
      prescriptionRequired: json['prescription_required'] ?? json['prescriptionRequired'] ?? false,
      contraindications: json['contraindications'] as String?,
      analogReason: json['analog_reason'] as String?,
      analogScore: json['analog_score'] as int?,
      limitRetailPrice: json['limit_retail_price'] as double?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'manufacturer': manufacturer,
      'country': country,
      'price': price,
      'oldPrice': oldPrice,
      'stock': stock,
      'description': description,
      'imageUrl': imageUrl,
      'imageFit': imageFit,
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
      'analogs': analogs,
      'prescriptionRequired': prescriptionRequired,
      'contraindications': contraindications,
      'analogReason': analogReason,
      'analogScore': analogScore,
      'limitRetailPrice': limitRetailPrice,
    };
  }

  /// Форматированная цена
  String get formattedPrice => price != null ? '${price!.toStringAsFixed(0)} ₸' : 'Цена не указана';

  /// Скидка в процентах
  int? get discountPercent {
    if (oldPrice == null || price == null || oldPrice! <= price!) return null;
    return ((1 - price! / oldPrice!) * 100).round();
  }
}
