import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/services/dependency_injection.dart';
import 'presentation/providers/medicine_provider.dart';
import 'presentation/pages/add_medicine_page.dart';

/// Точка входа в приложение
/// Инициализирует зависимости и запускает Flutter приложение
Future<void> main() async {
  // Убеждаемся, что Flutter инициализирован
  WidgetsFlutterBinding.ensureInitialized();
  
  // Инициализируем все зависимости приложения
  await initializeDependencies();
  
  // Запускаем приложение
  runApp(const PharmacyApp());
}

/// Корневой виджет приложения
/// Настраивает тему и провайдеры для всего приложения
class PharmacyApp extends StatelessWidget {
  const PharmacyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Регистрируем MedicineProvider как ChangeNotifierProvider
        ChangeNotifierProvider<MedicineProvider>(
          create: (context) => sl<MedicineProvider>()..initialize(),
        ),
      ],
      child: MaterialApp(
        title: 'Фармацевт',
        theme: ThemeData(
          // Основная цветовая схема приложения
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: Brightness.light,
          ),
          
          // Включаем Material 3 дизайн
          useMaterial3: true,
          
          // Настройка темы AppBar
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
            elevation: 2,
            centerTitle: true,
          ),
          
          // Настройка темы карточек
          cardTheme: const CardThemeData(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
          
          // Настройка темы кнопок
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          
          // Настройка темы иконок
          iconTheme: const IconThemeData(
            color: Colors.teal,
          ),
        ),
        
        // Убираем баннер отладки
        debugShowCheckedModeBanner: false,
        
        // Главная страница приложения
        home: const HomePage(),
      ),
    );
  }
}

/// Главный экран приложения: список популярных лекарств
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DariVIEW'),
      ),
      body: Consumer<MedicineProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 12),
                    Text(
                      provider.error!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: provider.loadPopularMedicines,
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (provider.popularMedicines.isEmpty) {
            return const Center(
              child: Text('Нет данных о лекарствах'),
            );
          }

          return RefreshIndicator(
            onRefresh: provider.loadPopularMedicines,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.popularMedicines.length,
              itemBuilder: (context, index) {
                final med = provider.popularMedicines[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(med.name),
                    subtitle: Text(
                      '${med.manufacturer}\nВ наличии: ${med.stock}',
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (med.price != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Text('${med.price!.toStringAsFixed(0)} ₽'),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Удалить лекарство'),
                                content: Text('Удалить "${med.name}"?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(false),
                                    child: const Text('Отмена'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(true),
                                    child: const Text('Удалить'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              await context.read<MedicineProvider>().deleteMedicine(med.id);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const AddMedicinePage()),
          );
          if (result == true) {
            // После успешного добавления можно обновить список с backend
            // или оставить, так как мы уже вставили элемент локально
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

