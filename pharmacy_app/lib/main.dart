import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/services/dependency_injection.dart';
import 'core/theme/hims_theme.dart';
import 'presentation/providers/medicine_provider.dart';
import 'presentation/providers/favorites_provider.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/cart_provider.dart';
import 'presentation/pages/main_navigation_page.dart';
import 'presentation/pages/onboarding_page.dart';
import 'presentation/pages/login_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Точка входа в приложение
/// Инициализирует зависимости и запускает Flutter приложение
Future<void> main() async {
  // Убеждаемся, что Flutter инициализирован
  WidgetsFlutterBinding.ensureInitialized();
  
  // Инициализируем все зависимости приложения
  await initializeDependencies();
  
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
        ChangeNotifierProvider<CartProvider>(
          create: (context) => sl<CartProvider>(),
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
            theme: HimsTheme.lightTheme,
            darkTheme: HimsTheme.darkTheme,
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

