import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../presentation/providers/medicine_provider.dart';
import '../../presentation/providers/favorites_provider.dart';
import '../../presentation/providers/theme_provider.dart';
import '../../presentation/providers/auth_provider.dart';
import '../../presentation/providers/cart_provider.dart';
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

/// Инициализация SharedPreferences
Future<SharedPreferences> _initSharedPreferences() async {
  return await SharedPreferences.getInstance();
}

/// Регистрация core сервисов
Future<void> _registerCoreServices() async {
  // SharedPreferences
  final prefs = await _initSharedPreferences();
  sl.registerLazySingleton<SharedPreferences>(() => prefs);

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
  
  sl.registerFactory<FavoritesProvider>(
    () => FavoritesProvider(sl<SharedPreferences>()),
  );
  
  sl.registerFactory<ThemeProvider>(
    () => ThemeProvider(sl<SharedPreferences>()),
  );
  
  sl.registerFactory<AuthProvider>(
    () => AuthProvider(sl<SharedPreferences>()),
  );
  
  sl.registerFactory<CartProvider>(
    () => CartProvider(sl<SharedPreferences>()),
  );
}

/// Очистка всех зависимостей
/// Использовать только для тестов
Future<void> resetDependencies() async {
  await sl.reset();
}
