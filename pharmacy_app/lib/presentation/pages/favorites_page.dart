import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';
import '../providers/favorites_provider.dart';
import '../widgets/hims_medicine_card.dart';
import '../../core/theme/hims_theme.dart';
import 'medicine_detail_page.dart';
import 'main_navigation_page.dart';

/// Страница избранных лекарств
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final medicineProvider = context.watch<MedicineProvider>();
    final favoritesProvider = context.watch<FavoritesProvider>();

    // Получаем избранные лекарства
    final favoriteMedicines = medicineProvider.popularMedicines
        .where((med) => favoritesProvider.isFavorite(med.id))
        .toList();

    // Также добавляем из результатов поиска
    favoriteMedicines.addAll(
      medicineProvider.searchResults
          .where((med) => favoritesProvider.isFavorite(med.id))
          .where((med) => !favoriteMedicines.any((m) => m.id == med.id)),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Избранное'),
      ),
      body: favoriteMedicines.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 64,
                    color: HimsTheme.grayMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Нет избранных лекарств',
                    style: TextStyle(
                      fontSize: 18,
                      color: HimsTheme.grayDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Добавьте лекарства в избранное',
                    style: TextStyle(
                      fontSize: 14,
                      color: HimsTheme.grayMedium,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Переключаемся на главную вкладку (индекс 0)
                      final mainNav = context.findAncestorStateOfType<MainNavigationPageState>();
                      mainNav?.switchToTab(0);
                    },
                    icon: const Icon(Icons.search),
                    label: const Text('Искать лекарства'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HimsTheme.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                await medicineProvider.loadPopularMedicines();
              },
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: favoriteMedicines.length,
                itemBuilder: (context, index) {
                  final medicine = favoriteMedicines[index];
                  return HimsMedicineCard(
                    medicine: medicine,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MedicineDetailPage(
                            medicineId: medicine.id,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
    );
  }
}

