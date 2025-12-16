import 'package:dartz/dartz.dart';
import '../errors/failures.dart';

/// Базовый класс для всех use cases
/// Параметризован типом возвращаемого значения [Type] и параметров [Params]
abstract class UseCase<Type, Params> {
  /// Выполняет use case с переданными параметрами
  /// Возвращает Either с результатом или ошибкой
  Future<Either<Failure, Type>> call(Params params);
}

/// Класс для use cases, которые не требуют параметров
class NoParams {
  const NoParams();
  
  @override
  bool operator ==(Object other) => other is NoParams;
  
  @override
  int get hashCode => 0;
}
