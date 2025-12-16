import 'package:dartz/dartz.dart';
import '../entities/medicine.dart';
import '../repositories/medicine_repository.dart';
import '../../core/errors/failures.dart';
import '../../core/usecases/usecase.dart';

/// Use case для получения популярных лекарств
/// Инкапсулирует бизнес-логику получения списка популярных лекарств
class GetPopularMedicinesUseCase implements UseCase<List<Medicine>, NoParams> {
  final MedicineRepository _repository;

  GetPopularMedicinesUseCase(this._repository);

  @override
  Future<Either<Failure, List<Medicine>>> call(NoParams params) async {
    return await _repository.getPopularMedicines();
  }
}
