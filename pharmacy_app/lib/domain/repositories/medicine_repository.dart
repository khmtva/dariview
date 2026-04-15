import 'package:dartz/dartz.dart';
import '../entities/medicine.dart';
import '../../core/errors/failures.dart';

/// Интерфейс репозитория лекарств
/// Определяет контракт для работы с лекарственными средствами
abstract class MedicineRepository {
  /// Получить список популярных лекарств
  /// Возвращает [Right] со списком лекарств или [Left] с ошибкой
  Future<Either<Failure, List<Medicine>>> getPopularMedicines();

  /// Поиск лекарств по запросу
  /// [query] - поисковый запрос
  /// Возвращает [Right] со списком найденных лекарств или [Left] с ошибкой
  Future<Either<Failure, List<Medicine>>> searchMedicines(String query);

  /// Распознать лекарство по изображению
  /// [imagePath] - путь к файлу изображения
  /// Возвращает [Right] с распознанным лекарством или [Left] с ошибкой
  Future<Either<Failure, Medicine>> recognizeMedicine(String imagePath);

  /// Получить аналоги лекарства
  /// [medicineId] - идентификатор лекарства
  /// Возвращает [Right] со списком аналогов или [Left] с ошибкой
  Future<Either<Failure, List<Medicine>>> getMedicineAnalogs(String medicineId);

  /// Получить детальную информацию о лекарстве
  /// [medicineId] - идентификатор лекарства
  /// Возвращает [Right] с детальной информацией или [Left] с ошибкой
  Future<Either<Failure, Medicine>> getMedicineById(String medicineId);

  /// Получить лекарства по производителю
  /// [manufacturer] - название производителя
  /// Возвращает [Right] со списком лекарств или [Left] с ошибкой
  Future<Either<Failure, List<Medicine>>> getMedicinesByManufacturer(
    String manufacturer,
  );

  /// Получить лекарства по активному веществу
  /// [activeSubstance] - название активного вещества
  /// Возвращает [Right] со списком лекарств или [Left] с ошибкой
  Future<Either<Failure, List<Medicine>>> getMedicinesByActiveSubstance(
    String activeSubstance,
  );

  /// Сохранить лекарство в избранное (локально)
  /// [medicine] - лекарство для сохранения
  /// Возвращает [Right] с успешным результатом или [Left] с ошибкой
  Future<Either<Failure, void>> saveMedicineToFavorites(Medicine medicine);

  /// Удалить лекарство из избранного (локально)
  /// [medicineId] - идентификатор лекарства
  /// Возвращает [Right] с успешным результатом или [Left] с ошибкой
  Future<Either<Failure, void>> removeMedicineFromFavorites(String medicineId);

  /// Получить список избранных лекарств (локально)
  /// Возвращает [Right] со списком избранных лекарств или [Left] с ошибкой
  Future<Either<Failure, List<Medicine>>> getFavoriteMedicines();

  /// Проверить, находится ли лекарство в избранном
  /// [medicineId] - идентификатор лекарства
  /// Возвращает [Right] с результатом проверки или [Left] с ошибкой
  Future<Either<Failure, bool>> isMedicineFavorite(String medicineId);
}
