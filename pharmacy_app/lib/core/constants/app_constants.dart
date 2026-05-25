import 'package:flutter/foundation.dart';

/// Константы приложения
/// Содержит все основные константы, используемые в приложении
class AppConstants {
  // Приватный конструктор для предотвращения создания экземпляра
  AppConstants._();

  // API константы
  static const String apiBaseUrl = "http://10.116.190.211:8008/api/v1";
  static const String imageBaseUrl = "http://10.116.190.211:8008";

  static const String apiVersion = 'v1';
  static const int connectTimeout = 30000; // 30 секунд
  static const int receiveTimeout = 30000; // 30 секунд

  // Константы для кэширования
  static const Duration cacheExpiration = Duration(hours: 1);
  static const int maxCacheSize =
      100; // Максимальное количество элементов в кэше

  // Константы UI
  static const double defaultPadding = 16.0;
  static const double cardRadius = 12.0;
  static const double buttonRadius = 8.0;
  static const Duration animationDuration = Duration(milliseconds: 300);

  // Константы для камеры
  static const double maxImageWidth = 1920.0;
  static const double maxImageHeight = 1080.0;
  static const int imageQuality = 85;

  // Константы для поиска
  static const int minSearchQueryLength = 2;
  static const int maxSearchResults = 50;

  // Константы для валидации
  static const int maxMedicineNameLength = 100;
  static const int maxDescriptionLength = 500;

  // Error messages
  static const String networkError = 'Ошибка подключения к сети';
  static const String serverError = 'Ошибка сервера';
  static const String noDataError = 'Данные не найдены';
  static const String permissionError = 'Необходимы разрешения';
  static const String cameraError = 'Ошибка камеры';
  static const String imageProcessingError = 'Ошибка обработки изображения';
}
