import 'dart:io';
import 'package:dartz/dartz.dart';
import '../entities/medicine.dart';
import '../repositories/medicine_repository.dart';
import '../../core/errors/failures.dart';
import '../../core/usecases/usecase.dart';

/// Use case для распознавания лекарства по изображению
/// Инкапсулирует бизнес-логику распознавания лекарств с помощью ML
class RecognizeMedicineUseCase implements UseCase<Medicine, RecognizeParams> {
  final MedicineRepository _repository;

  RecognizeMedicineUseCase(this._repository);

  @override
  Future<Either<Failure, Medicine>> call(RecognizeParams params) async {
    // Валидация файла изображения
    final file = File(params.imagePath);
    
    if (!await file.exists()) {
      return const Left(
        ImageProcessingFailure(
          message: 'Image file not found',
          code: 'FILE_NOT_FOUND',
        ),
      );
    }

    // Проверка размера файла (максимум 10MB)
    final fileSize = await file.length();
    if (fileSize > 10 * 1024 * 1024) {
      return const Left(
        ImageProcessingFailure(
          message: 'Image file too large (max 10MB)',
          code: 'FILE_TOO_LARGE',
        ),
      );
    }

    // Проверка формата файла
    final fileName = file.path.toLowerCase();
    if (!fileName.endsWith('.jpg') && 
        !fileName.endsWith('.jpeg') && 
        !fileName.endsWith('.png')) {
      return const Left(
        ImageProcessingFailure(
          message: 'Unsupported image format. Use JPG, JPEG or PNG',
          code: 'UNSUPPORTED_FORMAT',
        ),
      );
    }

    return await _repository.recognizeMedicine(params.imagePath);
  }
}

/// Параметры для распознавания лекарства
class RecognizeParams {
  final String imagePath;

  RecognizeParams({required this.imagePath});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecognizeParams && 
          runtimeType == other.runtimeType && 
          imagePath == other.imagePath;

  @override
  int get hashCode => imagePath.hashCode;

  @override
  String toString() => 'RecognizeParams{imagePath: $imagePath}';
}
