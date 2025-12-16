import 'package:equatable/equatable.dart';

/// Базовый класс для всех failure'ов в приложении
/// Failure - это ошибки бизнес-логики, которые могут быть обработаны на уровне UI
abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure({
    required this.message,
    this.code,
  });

  @override
  List<Object?> get props => [message, code];
}

/// Failure для сетевых ошибок
class NetworkFailure extends Failure {
  const NetworkFailure({
    required String message,
    String? code,
  }) : super(message: message, code: code);
}

/// Failure для ошибок сервера
class ServerFailure extends Failure {
  final int? statusCode;

  const ServerFailure({
    required String message,
    this.statusCode,
    String? code,
  }) : super(message: message, code: code);

  @override
  List<Object?> get props => [message, code, statusCode];
}

/// Failure для ошибок кэширования
class CacheFailure extends Failure {
  const CacheFailure({
    required String message,
    String? code,
  }) : super(message: message, code: code);
}

/// Failure для ошибок камеры
class CameraFailure extends Failure {
  const CameraFailure({
    required String message,
    String? code,
  }) : super(message: message, code: code);
}

/// Failure для ошибок обработки изображений
class ImageProcessingFailure extends Failure {
  const ImageProcessingFailure({
    required String message,
    String? code,
  }) : super(message: message, code: code);
}

/// Failure для ошибок валидации
class ValidationFailure extends Failure {
  final Map<String, String>? fieldErrors;

  const ValidationFailure({
    required String message,
    this.fieldErrors,
    String? code,
  }) : super(message: message, code: code);

  @override
  List<Object?> get props => [message, code, fieldErrors];
}

/// Failure для ошибок разрешений
class PermissionFailure extends Failure {
  const PermissionFailure({
    required String message,
    String? code,
  }) : super(message: message, code: code);
}

/// Failure для неизвестных ошибок
class UnknownFailure extends Failure {
  const UnknownFailure({
    required String message,
    String? code,
  }) : super(message: message, code: code);
}
