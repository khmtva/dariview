import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/network_service.dart';
import '../../core/errors/exceptions.dart';
import '../models/medicine_ui_model.dart';

class MedicineProvider extends ChangeNotifier {
  final NetworkService _networkService = NetworkService();
  static const String _recentScansKey = 'recent_scanned_medicines';

  bool isLoading = false;
  String? error;

  List<MedicineUiModel> popularMedicines = [];
  List<MedicineUiModel> searchResults = [];
  MedicineUiModel? recognizedMedicine;
  double? recognitionConfidence;
  List<MedicineUiModel> medicineAnalogs = [];
  MedicineUiModel? selectedMedicine;
  List<MedicineUiModel> recentScannedMedicines = [];

  void initialize() {
    loadPopularMedicines();
    _loadRecentScans();
  }

  Future<void> loadPopularMedicines() async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      final endpoint = 'medicines/popular';
      
      // ИСПРАВЛЕНИЕ: используем .get() вместо .getList(), 
      // так как бэкенд возвращает объект {"medicines": [...]}
      final response = await _networkService.get(endpoint);

      // Извлекаем список из ключа 'medicines'
      final List<dynamic> items = (response['medicines'] as List?) ?? [];
      
      popularMedicines = items
          .whereType<Map<String, dynamic>>()
          .map(MedicineUiModel.fromJson)
          .toList();
          
    } catch (e) {
      debugPrint('ERROR loadPopularMedicines: $e');
      error = 'Ошибка загрузки популярных: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMedicinesByCategory(String category, {int page = 1, int perPage = 20}) async {
    try {
      isLoading = true;
      error = null;
      // Очищаем предыдущие результаты, чтобы пользователь видел процесс загрузки
      searchResults = []; 
      notifyListeners();

      final endpoint = 'medicines/by-category/$category?page=$page&per_page=$perPage';
      final response = await _networkService.get(endpoint);

      // Извлекаем список из ключа 'medicines'
      final List<dynamic> medicinesList = (response['medicines'] as List?) ?? [];
      
      searchResults = medicinesList
          .whereType<Map<String, dynamic>>()
          .map(MedicineUiModel.fromJson)
          .toList();

    } catch (e) {
      debugPrint('ERROR loadMedicinesByCategory: $e');
      error = 'Ошибка загрузки категории: $e';
      searchResults = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteMedicine(String id) async {
    try {
      final endpoint = 'medicines/$id';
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

  Future<bool> createMedicine({
    required String name,
    required String manufacturer,
    required double price,
    double? limitRetailPrice,
    String? description,
    String? imageUrl,
    String imageFit = 'contain',
    List<String>? activeSubstances,
    bool prescriptionRequired = false,
    String? dosage,
    String? contraindications,
  }) async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      final endpoint = 'medicines';
      final body = <String, dynamic>{
        'name': name,
        'manufacturer': manufacturer,
        'price': price,
        if (limitRetailPrice != null) 'limit_retail_price': limitRetailPrice,
        if (description != null && description.isNotEmpty) 'description': description,
        if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
        'image_fit': imageFit,
        if (activeSubstances != null && activeSubstances.isNotEmpty)
          'active_substances': activeSubstances,
        'prescription_required': prescriptionRequired,
        if (dosage != null && dosage.isNotEmpty) 'dosage': dosage,
        if (contraindications != null && contraindications.isNotEmpty)
          'contraindications': contraindications,
      };

      final response = await _networkService.post(endpoint, body: body);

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

  Future<bool> updateMedicine(
    String id, {
    String? name,
    String? manufacturer,
    double? price,
    double? limitRetailPrice,
    String? description,
    String? imageUrl,
    String? imageFit,
    List<String>? activeSubstances,
    bool? prescriptionRequired,
    String? dosage,
    String? contraindications,
  }) async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      final endpoint = 'medicines/$id';
      final body = <String, dynamic>{
        if (name != null) 'name': name,
        if (manufacturer != null) 'manufacturer': manufacturer,
        if (price != null) 'price': price,
        if (limitRetailPrice != null) 'limit_retail_price': limitRetailPrice,
        if (description != null) 'description': description,
        if (imageUrl != null) 'image_url': imageUrl,
        if (imageFit != null) 'image_fit': imageFit,
        if (activeSubstances != null) 'active_substances': activeSubstances,
        if (prescriptionRequired != null) 'prescription_required': prescriptionRequired,
        if (dosage != null) 'dosage': dosage,
        if (contraindications != null) 'contraindications': contraindications,
      };

      await _networkService.put(endpoint, body: body);

      await loadPopularMedicines();
      return true;
    } catch (e) {
      error = 'Ошибка обновления: $e';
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

      final endpoint = 'medicines/search-text';
      final data = await _networkService.post(endpoint, body: {
        'query': query,
      });

      final items = (data['medicines'] as List?) ?? [];
      searchResults = items
          .whereType<Map<String, dynamic>>()
          .map(MedicineUiModel.fromJson)
          .toList();
    } catch (e) {
      error = 'Ошибка поиска: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadMedicineDetails(String medicineId) async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      try {
        final endpoint = 'medicines/$medicineId';
        final response = await _networkService.get(endpoint);
        selectedMedicine = MedicineUiModel.fromJson(response);
        await loadMedicineAnalogs(medicineId);
        return true;
      } catch (idError) {
        await searchMedicines(medicineId);

        if (searchResults.isNotEmpty) {
          selectedMedicine = searchResults.first;
          await loadMedicineAnalogs(selectedMedicine!.id);
          return true;
        } else {
          error = 'Лекарство не найдено в базе';
          return false;
        }
      }
    } catch (e) {
      error = 'Ошибка загрузки: $e';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> recognizeMedicine(
    String imagePath, {
    List<int>? bytes,
    String? fileName,
  }) async {
    try {
      isLoading = true;
      error = null;
      recognizedMedicine = null;
      recognitionConfidence = null;
      notifyListeners();

      if (bytes != null) {
        final base64String = base64Encode(bytes);
        final endpoint = 'medicines/recognize-base64';

        try {
          final response = await _networkService.post(endpoint, body: {
            'image': 'data:image/jpeg;base64,$base64String'
          });

          final medicineData = response['medicine'] as Map<String, dynamic>?;
          if (medicineData != null) {
            recognizedMedicine = MedicineUiModel.fromJson(medicineData);
            recognitionConfidence = (response['confidence'] as num?)?.toDouble();
            await _addToRecentScans(recognizedMedicine!);
            return true;
          }

          error = 'Лекарство не распознано';
          return false;
        } catch (e) {
          if (e is ServerException) {
            if (e.statusCode == 404) {
              if (e.message.contains('Unable to extract text from image')) {
                error = 'Не удалось прочитать текст с изображения. Попробуйте сделать более четкое фото.';
              } else {
                error = e.message;
              }
            } else if (e.statusCode == 400) {
              error = e.message;
            } else {
              error = 'Ошибка сервера: ${e.message}';
            }
          } else {
            error = 'Ошибка распознавания: $e';
          }
          return false;
        }
      }

      error = 'Нет данных изображения';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadMedicineAnalogs(String medicineId) async {
    try {
      final endpoint = 'medicines/$medicineId/analogs';
      final response = await _networkService.get(endpoint);

      final analogsList = response['analogs'] as List? ?? [];
      medicineAnalogs = analogsList
          .whereType<Map<String, dynamic>>()
          .map(MedicineUiModel.fromJson)
          .toList();

      notifyListeners();
    } catch (e) {
      medicineAnalogs = [];
      notifyListeners();
    }
  }

  void clearRecognition() {
    recognizedMedicine = null;
    recognitionConfidence = null;
    notifyListeners();
  }

  void clearSelectedMedicine() {
    selectedMedicine = null;
    medicineAnalogs = [];
    notifyListeners();
  }

  void clearSearchResults() {
    searchResults = [];
    notifyListeners();
  }

  Future<String?> findMedicineImage(String query) async {
    try {
      isLoading = true;
      notifyListeners();

      final endpoint = 'medicines/find-image';
      final response = await _networkService.post(endpoint, body: {'query': query});

      return response['image_url'] as String?;
    } catch (e) {
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> uploadMedicineImage(String imagePath, {List<int>? bytes, String? fileName}) async {
    try {
      isLoading = true;
      notifyListeners();

      final endpoint = 'medicines/upload';
      final response = await _networkService.postMultipart(
        endpoint,
        imagePath,
        bytes: bytes,
        fileName: fileName
      );

      return response['url'] as String?;
    } catch (e) {
      error = 'Ошибка загрузки изображения';
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadRecentScans() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final List<String> stored = prefs.getStringList(_recentScansKey) ?? [];

      recentScannedMedicines = stored
          .map((raw) {
            try {
              return MedicineUiModel.fromJson(
                  Map<String, dynamic>.from(
                      (const JsonDecoder()).convert(raw)));
            } catch (_) {
              return null;
            }
          })
          .whereType<MedicineUiModel>()
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _addToRecentScans(MedicineUiModel medicine) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      recentScannedMedicines.removeWhere((m) => m.id == medicine.id);
      recentScannedMedicines.insert(0, medicine);

      if (recentScannedMedicines.length > 10) {
        recentScannedMedicines.removeRange(10, recentScannedMedicines.length);
      }

      final encoded = recentScannedMedicines
          .map((m) => (const JsonEncoder()).convert(m.toJson()))
          .toList();

      await prefs.setStringList(_recentScansKey, encoded);
      notifyListeners();
    } catch (_) {}
  }
}