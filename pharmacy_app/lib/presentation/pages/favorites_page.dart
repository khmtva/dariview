import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/favorites_provider.dart';
import '../providers/medicine_provider.dart';
import '../widgets/vertical_medicine_card.dart';
import 'medicine_detail_page.dart';
import '../../core/theme/hims_theme.dart';
import 'main_navigation_page.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Избранное'),
        centerTitle: true,
      ),
      body: Consumer2<FavoritesProvider, MedicineProvider>(
        builder: (context, favoritesProvider, medicineProvider, child) {
          final favoriteIds = favoritesProvider.favoriteIds;
          
          if (favoriteIds.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: HimsTheme.lightBlue,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border,
                        size: 64,
                        color: HimsTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Нет избранных лекарств',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Добавляйте лекарства в избранное,\nчтобы они всегда были под рукой',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            HimsTheme.primaryBlue,
                            HimsTheme.secondaryBlue,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: HimsTheme.primaryBlue.withOpacity(0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final mainNav = context.findAncestorStateOfType<MainNavigationPageState>();
                          mainNav?.switchToTab(0);
                        },
                        icon: const Icon(Icons.search, size: 20),
                        label: const Text('Найти лекарство'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: HimsTheme.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          // Фильтруем медикаменты по ID из избранного
          final favoriteMedicines = [
            ...medicineProvider.popularMedicines.where((m) => favoriteIds.contains(m.id)),
            ...medicineProvider.searchResults.where((m) => favoriteIds.contains(m.id)),
          ].toSet().toList(); // Убираем дубликаты

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            // Фиксируем сетку: 2 колонки
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              // Соотношение сторон, чтобы избежать overflow (высота больше ширины)
              childAspectRatio: 0.7, 
            ),
            itemCount: favoriteMedicines.length,
            itemBuilder: (context, index) {
              return VerticalMedicineCard(
                medicine: favoriteMedicines[index],
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MedicineDetailPage(
                        medicineId: favoriteMedicines[index].id,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}