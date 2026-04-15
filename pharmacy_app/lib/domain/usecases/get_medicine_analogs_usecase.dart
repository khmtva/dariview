import 'package:dartz/dartz.dart';
import '../entities/medicine.dart';
import '../repositories/medicine_repository.dart';
import '../../core/errors/failures.dart';
import '../../core/usecases/usecase.dart';

/// Use case для получения аналогов лекарства
/// Инкапсулирует бизнес-логику поиска аналогичных лекарств
class GetMedicineAnalogsUseCase
    implements UseCase<List<Medicine>, MedicineIdParams> {
  final MedicineRepository _repository;

  GetMedicineAnalogsUseCase(this._repository);

  @override
  Future<Either<Failure, List<Medicine>>> call(MedicineIdParams params) async {
    // Валидация ID лекарства
    if (params.medicineId.trim().isEmpty) {
      return const Left(
        ValidationFailure(
          message: 'Medicine ID cannot be empty',
          code: 'EMPTY_MEDICINE_ID',
        ),
      );
    }

    return await _repository.getMedicineAnalogs(params.medicineId);
  }
}

/// Параметры для операций с ID лекарства
class MedicineIdParams {
  final String medicineId;

  MedicineIdParams({required this.medicineId});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MedicineIdParams &&
          runtimeType == other.runtimeType &&
          medicineId == other.medicineId;

  @override
  int get hashCode => medicineId.hashCode;

  @override
  String toString() => 'MedicineIdParams{medicineId: $medicineId}';
}
