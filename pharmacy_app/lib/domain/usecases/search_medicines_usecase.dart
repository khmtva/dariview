import 'package:dartz/dartz.dart';
import '../entities/medicine.dart';
import '../repositories/medicine_repository.dart';
import '../../core/errors/failures.dart';
import '../../core/usecases/usecase.dart';

/// Use case для поиска лекарств
/// Инкапсулирует бизнес-логику поиска лекарств по запросу
class SearchMedicinesUseCase implements UseCase<List<Medicine>, SearchParams> {
  final MedicineRepository _repository;

  SearchMedicinesUseCase(this._repository);

  @override
  Future<Either<Failure, List<Medicine>>> call(SearchParams params) async {
    // Валидация параметров поиска
    if (params.query.trim().isEmpty) {
      return const Right([]);
    }

    return await _repository.searchMedicines(params.query);
  }
}

/// Параметры для поиска лекарств
class SearchParams {
  final String query;

  SearchParams({required this.query});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SearchParams &&
          runtimeType == other.runtimeType &&
          query == other.query;

  @override
  int get hashCode => query.hashCode;

  @override
  String toString() => 'SearchParams{query: $query}';
}
