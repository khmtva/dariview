import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/network_service.dart';

/// UI-модель лекарства для отображения на экране
class MedicineUiModel {
  final String id;
  final String name;
  final String manufacturer;
  final double? price;
  final int stock;
  final String? description;
  final String? imageUrl;
  final List<String> activeSubstances;
  final bool prescriptionRequired;
  final String? dosage;
  final String? contraindications;

  const MedicineUiModel({
    required this.id,
    required this.name,
    required this.manufacturer,
    this.price,
    this.stock = 0,
    this.description,
    this.imageUrl,
    this.activeSubstances = const [],
    this.prescriptionRequired = false,
    this.dosage,
    this.contraindications,
  });

  factory MedicineUiModel.fromJson(Map<String, dynamic> json) {
    final priceValue = json['price'];
    double? price;

    if (priceValue is num) {
      price = priceValue.toDouble();
    } else if (priceValue is String) {
      price = double.tryParse(priceValue);
    }

    final stockValue = json['stock'];
    int stock = 0;
    if (stockValue is int) {
      stock = stockValue;
    } else if (stockValue is String) {
      stock = int.tryParse(stockValue) ?? 0;
    }

    final activeSubstancesList = json['active_substances'];
    List<String> activeSubstances = [];
    if (activeSubstancesList is List) {
      activeSubstances = activeSubstancesList
          .whereType<String>()
          .toList();
    }

    return MedicineUiModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '') as String,
      manufacturer: (json['manufacturer'] ?? '') as String,
      price: price,
      stock: stock,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      activeSubstances: activeSubstances,
      prescriptionRequired: json['prescription_required'] as bool? ?? false,
      dosage: json['dosage'] as String?,
      contraindications: json['contraindications'] as String?,
    );
  }
}

class MedicineProvider extends ChangeNotifier {
  final NetworkService _networkService = NetworkService();

  bool isLoading = false;
  String? error;

  final List<MedicineUiModel> popularMedicines = [];
  final List<MedicineUiModel> searchResults = [];
  MedicineUiModel? recognizedMedicine;
  double? recognitionConfidence;
  List<MedicineUiModel> medicineAnalogs = [];
  MedicineUiModel? selectedMedicine;

  void initialize() {
    loadPopularMedicines();
  }

  Future<void> loadPopularMedicines() async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      final endpoint = '${AppConstants.apiVersion}/medicines/popular';
      final data = await _networkService.getList(endpoint);

      popularMedicines
        ..clear()
        ..addAll(
          data
              .whereType<Map<String, dynamic>>()
              .map(MedicineUiModel.fromJson),
        );
    } catch (e) {
      error = 'Ошибка загрузки: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Удалить лекарство по ID через backend и обновить локальный список
  Future<bool> deleteMedicine(String id) async {
    try {
      final endpoint = '${AppConstants.apiVersion}/medicines/$id';
      await _networkService.delete(endpoint);

      popularMedicines.removeWhere((m) => m.id == id);
      searchResults.removeWhere((m) => m.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      error = 'Ошибка удаления: $e';
      notifyListeners();
      return false;
    }
  }

  /// Создать новое лекарство через backend
  /// Возвращает true при успехе
  Future<bool> createMedicine({
    required String name,
    required String manufacturer,
    required double price,
    String? description,
    String? imageUrl,
    List<String>? activeSubstances,
    bool prescriptionRequired = false,
    String? dosage,
    String? contraindications,
  }) async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      final endpoint = '${AppConstants.apiVersion}/medicines';
      final body = <String, dynamic>{
        'name': name,
        'manufacturer': manufacturer,
        'price': price,
        if (description != null && description.isNotEmpty) 'description': description,
        if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
        if (activeSubstances != null && activeSubstances.isNotEmpty)
          'active_substances': activeSubstances,
        'prescription_required': prescriptionRequired,
        if (dosage != null && dosage.isNotEmpty) 'dosage': dosage,
        if (contraindications != null && contraindications.isNotEmpty)
          'contraindications': contraindications,
      };

      final response = await _networkService.post(endpoint, body: body);

      // Обновляем список популярных лекарств, добавив новое в начало
      final created = MedicineUiModel.fromJson(response);
      popularMedicines.insert(0, created);
      notifyListeners();

      return true;
    } catch (e) {
      error = 'Ошибка создания: $e';
      notifyListeners();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchMedicines(String query) async {
    if (query.trim().length < AppConstants.minSearchQueryLength) {
      return;
    }

    try {
      isLoading = true;
      error = null;
      searchResults.clear();
      notifyListeners();

      final endpoint =
          '${AppConstants.apiVersion}/medicines/search?q=${Uri.encodeQueryComponent(query)}';
      final data = await _networkService.get(endpoint);

      final items = (data['medicines'] as List?) ?? [];
      searchResults.addAll(
        items
            .whereType<Map<String, dynamic>>()
            .map(MedicineUiModel.fromJson),
      );
    } catch (e) {
      error = 'Ошибка поиска: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Распознать лекарство по изображению
  /// [imagePath] - путь к файлу изображения
  /// Возвращает true при успехе
  Future<bool> recognizeMedicine(String imagePath) async {
    try {
      isLoading = true;
      error = null;
      recognizedMedicine = null;
      recognitionConfidence = null;
      notifyListeners();

      final endpoint = '${AppConstants.apiVersion}/medicines/recognize';
      final response = await _networkService.postMultipart(
        endpoint,
        imagePath,
        fieldName: 'image',
      );

      final medicineData = response['medicine'] as Map<String, dynamic>?;
      if (medicineData != null) {
        recognizedMedicine = MedicineUiModel.fromJson(medicineData);
        recognitionConfidence = (response['confidence'] as num?)?.toDouble();
        return true;
      }

      error = 'Лекарство не распознано';
      return false;
    } catch (e) {
      error = 'Ошибка распознавания: $e';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Получить детальную информацию о лекарстве
  Future<bool> loadMedicineDetails(String medicineId) async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      final endpoint = '${AppConstants.apiVersion}/medicines/$medicineId';
      final response = await _networkService.get(endpoint);

      selectedMedicine = MedicineUiModel.fromJson(response);
      
      // Загружаем аналоги
      await loadMedicineAnalogs(medicineId);

      return true;
    } catch (e) {
      error = 'Ошибка загрузки: $e';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Получить аналоги лекарства
  Future<void> loadMedicineAnalogs(String medicineId) async {
    try {
      final endpoint = '${AppConstants.apiVersion}/medicines/$medicineId/analogs';
      final response = await _networkService.get(endpoint);

      final analogsList = response['analogs'] as List? ?? [];
      medicineAnalogs = analogsList
          .whereType<Map<String, dynamic>>()
          .map(MedicineUiModel.fromJson)
          .toList();

      notifyListeners();
    } catch (e) {
      // Не критичная ошибка, просто не показываем аналоги
      medicineAnalogs = [];
      notifyListeners();
    }
  }

  /// Очистить результаты распознавания
  void clearRecognition() {
    recognizedMedicine = null;
    recognitionConfidence = null;
    notifyListeners();
  }

  /// Очистить выбранное лекарство
  void clearSelectedMedicine() {
    selectedMedicine = null;
    medicineAnalogs = [];
    notifyListeners();
  }
}