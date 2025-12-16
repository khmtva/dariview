import 'package:equatable/equatable.dart';

/// Базовый класс для всех исключений в приложении
/// Используется для унификации обработки ошибок
abstract class AppException extends Equatable implements Exception {
  final String message;
  final String? code;
  final dynamic details;

  const AppException({
    required this.message,
    this.code,
    this.details,
  });

  @override
  List<Object?> get props => [message, code, details];

  @override
  String toString() => 'AppException: $message';
}

/// Исключение для сетевых ошибок
class NetworkException extends AppException {
  const NetworkException({
    required String message,
    String? code,
    dynamic details,
  }) : super(message: message, code: code, details: details);
}

/// Исключение для ошибок сервера
class ServerException extends AppException {
  final int? statusCode;

  const ServerException({
    required String message,
    this.statusCode,
    String? code,
    dynamic details,
  }) : super(message: message, code: code, details: details);

  @override
  List<Object?> get props => [message, code, details, statusCode];
}

/// Исключение для ошибок кэширования
class CacheException extends AppException {
  const CacheException({
    required String message,
    String? code,
    dynamic details,
  }) : super(message: message, code: code, details: details);
}

/// Исключение для ошибок камеры
class CameraException extends AppException {
  const CameraException({
    required String message,
    String? code,
    dynamic details,
  }) : super(message: message, code: code, details: details);
}

/// Исключение для ошибок обработки изображений
class ImageProcessingException extends AppException {
  const ImageProcessingException({
    required String message,
    String? code,
    dynamic details,
  }) : super(message: message, code: code, details: details);
}

/// Исключение для ошибок валидации
class ValidationException extends AppException {
  final Map<String, String>? fieldErrors;

  const ValidationException({
    required String message,
    this.fieldErrors,
    String? code,
    dynamic details,
  }) : super(message: message, code: code, details: details);

  @override
  List<Object?> get props => [message, code, details, fieldErrors];
}

/// Исключение для ошибок разрешений
class PermissionException extends AppException {
  const PermissionException({
    required String message,
    String? code,
    dynamic details,
  }) : super(message: message, code: code, details: details);
}
