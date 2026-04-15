import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/services/dependency_injection.dart';
import 'core/theme/app_theme.dart';
import 'core/services/network_service.dart';
import 'presentation/providers/medicine_provider.dart';
import 'presentation/providers/favorites_provider.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/pages/main_navigation_page.dart';
import 'presentation/pages/onboarding_page.dart';
import 'presentation/pages/login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Точка входа в приложение
/// Инициализирует зависимости и запускает Flutter приложение
Future<void> main() async {
  print('!!! MAIN: APP STARTING - This should always appear!');

  // Убеждаемся, что Flutter инициализирован
  WidgetsFlutterBinding.ensureInitialized();

  // Инициализируем все зависимости приложения
  await initializeDependencies();

  // Устанавливаем токен админа для тестирования
  NetworkService().setAuthToken(
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJhZG1pbkBwaGFybWFjeS5jb20iLCJleHAiOjE3NjY5NTEyNTZ9.Zx4s9518Qi1gTdyRm3gQODLAMQXL6oJz9CbWLFu7HSE',
  );

  // Проверяем, прошел ли пользователь onboarding
  final prefs = await SharedPreferences.getInstance();
  final onboardingCompleted = prefs.getBool('onboarding_completed') ?? false;

  // Запускаем приложение
  runApp(PharmacyApp(showOnboarding: !onboardingCompleted));
}

/// Корневой виджет приложения
/// Настраивает тему и провайдеры для всего приложения
class PharmacyApp extends StatelessWidget {
  final bool showOnboarding;

  const PharmacyApp({super.key, this.showOnboarding = false});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Регистрируем провайдеры
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => sl<AuthProvider>(),
        ),
        ChangeNotifierProvider<MedicineProvider>(
          create: (context) => sl<MedicineProvider>()..initialize(),
        ),
        ChangeNotifierProvider<FavoritesProvider>(
          create: (context) => sl<FavoritesProvider>(),
        ),
        ChangeNotifierProvider<ThemeProvider>(
          create: (context) => sl<ThemeProvider>(),
        ),
      ],
      child: Consumer2<ThemeProvider, AuthProvider>(
        builder: (context, themeProvider, authProvider, child) {
          return MaterialApp(
            title: 'DariVIEW',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: _getInitialRoute(authProvider),
          );
        },
      ),
    );
  }

  Widget _getInitialRoute(AuthProvider authProvider) {
    if (showOnboarding) {
      return const OnboardingPage();
    }

    if (authProvider.isAuthenticated) {
      return const MainNavigationPage();
    }

    return const LoginPage();
  }
}
