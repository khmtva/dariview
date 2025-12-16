import 'dart:io';
import 'package:image_picker/image_picker.dart';

/// Сервис для работы с камерой и изображениями
/// Предоставляет унифицированный интерфейс для съемки и выбора изображений
class CameraService {
  static final CameraService _instance = CameraService._internal();
  factory CameraService() => _instance;
  CameraService._internal();

  final ImagePicker _imagePicker = ImagePicker();

  /// Инициализация сервиса
  Future<void> initialize() async {
    // Базовая инициализация
  }

  /// Сделать фото
  /// Возвращает путь к сохраненному файлу
  Future<String> takePicture() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image == null) {
        throw Exception('No image captured');
      }

      return image.path;
    } catch (e) {
      throw Exception('Failed to take picture: $e');
    }
  }

  /// Выбрать изображение из галереи
  /// Возвращает путь к выбранному файлу
  Future<String> pickImageFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image == null) {
        throw Exception('No image selected');
      }

      return image.path;
    } catch (e) {
      throw Exception('Failed to pick image: $e');
    }
  }

  /// Освободить ресурсы
  void dispose() {
    // Освобождение ресурсов
  }
}
