import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/medicine_provider.dart';
import '../models/medicine_ui_model.dart';
import '../providers/favorites_provider.dart';
import '../../core/theme/hims_theme.dart';

class HimsMedicineCard extends StatelessWidget {
  final MedicineUiModel medicine;
  final VoidCallback? onTap;

  const HimsMedicineCard({super.key, required this.medicine, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Consumer<FavoritesProvider>(
      builder: (context, favoritesProvider, child) {
        final isFavorite = favoritesProvider.isFavorite(medicine.id);
        final isInStock = medicine.stock > 0;

        return GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            height: 100, // Фиксированная высота всей карточки
            decoration: BoxDecoration(
              color: HimsTheme.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: HimsTheme.grayLight.withOpacity(0.5), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // 1. БЛОК С ФОТО (Слева, квадратный)
                Container(
                  width: 100, // Ширина совпадает с высотой карточки
                  height: 100,
                  decoration: BoxDecoration(
                    color: HimsTheme.primaryBeige.withOpacity(0.4),
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(16),
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(10.0), // Отступы чтобы фото не липло к краям
                          child: (medicine.imageUrl != null && medicine.imageUrl!.isNotEmpty)
                              ? Image.network(
                                  medicine.imageUrl!,
                                  fit: BoxFit.contain, // ФОТО БУДЕТ ВИДНО ПОЛНОСТЬЮ
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.medication,
                                    size: 30,
                                    color: HimsTheme.grayMedium,
                                  ),
                                )
                              : const Icon(
                                  Icons.medication,
                                  size: 30,
                                  color: HimsTheme.grayMedium,
                                ),
                        ),
                      ),
                      // Кнопка избранного поверх фото
                      Positioned(
                        top: 6,
                        left: 6,
                        child: GestureDetector(
                          onTap: () => favoritesProvider.toggleFavorite(medicine.id),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.8),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isFavorite ? Icons.favorite : Icons.favorite_border,
                              size: 14,
                              color: isFavorite ? HimsTheme.accentRed : HimsTheme.grayMedium,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. БЛОК С ИНФОРМАЦИЕЙ (Справа, занимает остальное место)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Название лекарства
                        Text(
                          medicine.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: HimsTheme.black,
                            height: 1.2,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        // Производитель
                        Text(
                          medicine.manufacturer,
                          style: TextStyle(
                            fontSize: 11,
                            color: HimsTheme.grayMedium,
                          ),
                          maxLines: 1,
                        ),
                        const Spacer(),
                        // Нижний ряд: Цена и Статус
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (medicine.price != null)
                              Text(
                                '${medicine.price!.toStringAsFixed(0)} ₸',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: HimsTheme.primaryBlue,
                                ),
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isInStock
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isInStock ? 'Есть' : 'Нет',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isInStock ? Colors.green[700] : Colors.red[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}