import 'package:get_it/get_it.dart';

import '../../presentation/providers/medicine_provider.dart';
import '../services/camera_service.dart';
import '../services/network_service.dart';

/// Глобальный сервис локатор для dependency injection
/// Использует GetIt для управления зависимостями
final GetIt sl = GetIt.instance;

/// Инициализация всех зависимостей приложения
/// Вызывать в main() перед запуском приложения
Future<void> initializeDependencies() async {
  // Core services
  await _registerCoreServices();
  
  // Presentation layer
  await _registerPresentationLayer();
}

/// Регистрация core сервисов
Future<void> _registerCoreServices() async {
  // Network service
  sl.registerLazySingleton<NetworkService>(() => NetworkService());

  // Camera service
  sl.registerLazySingleton<CameraService>(() => CameraService());
}

/// Регистрация слоя представления (Presentation Layer)
Future<void> _registerPresentationLayer() async {
  // Providers
  sl.registerFactory<MedicineProvider>(
    () => MedicineProvider(),
  );
}

/// Очистка всех зависимостей
/// Использовать только для тестов
Future<void> resetDependencies() async {
  await sl.reset();
}
