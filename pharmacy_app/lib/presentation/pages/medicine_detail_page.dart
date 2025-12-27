import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/medicine_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/cart_provider.dart';
import '../../core/theme/hims_theme.dart';
import '../widgets/hims_medicine_card.dart';

/// Страница детальной информации о лекарстве с аналогами
class MedicineDetailPage extends StatefulWidget {
  final String medicineId;

  const MedicineDetailPage({
    super.key,
    required this.medicineId,
  });

  @override
  State<MedicineDetailPage> createState() => _MedicineDetailPageState();
}

class _MedicineDetailPageState extends State<MedicineDetailPage> {
  @override
  void initState() {
    super.initState();
    // Загружаем детальную информацию при открытии страницы
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MedicineProvider>().loadMedicineDetails(widget.medicineId);
    });
  }

  @override
  void dispose() {
    context.read<MedicineProvider>().clearSelectedMedicine();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MedicineProvider>();
    final medicine = provider.selectedMedicine;
    final favoritesProvider = context.watch<FavoritesProvider>();
    final cartProvider = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация о лекарстве'),
        actions: medicine != null
            ? [
                IconButton(
                  icon: Icon(
                    favoritesProvider.isFavorite(medicine.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: favoritesProvider.isFavorite(medicine.id)
                        ? HimsTheme.accentRed
                        : HimsTheme.black,
                  ),
                  onPressed: () {
                    favoritesProvider.toggleFavorite(medicine.id);
                  },
                ),
                PopupMenuButton(
                  icon: const Icon(Icons.more_vert, color: HimsTheme.black),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      child: Row(
                        children: [
                          Icon(Icons.share, size: 20),
                          SizedBox(width: 8),
                          Text('Поделиться'),
                        ],
                      ),
                    ),
                  ],
                ),
              ]
            : null,
      ),
      body: provider.isLoading && medicine == null
          ? const Center(child: CircularProgressIndicator())
          : medicine == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        provider.error ?? 'Лекарство не найдено',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          provider.loadMedicineDetails(widget.medicineId);
                        },
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Изображение продукта (в стиле hims)
                        Container(
                          height: 300,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: HimsTheme.primaryBeige,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.medication,
                            size: 120,
                            color: HimsTheme.black,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Название и количество
                        Text(
                          medicine.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: HimsTheme.black,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '60 таблеток', // Можно добавить в модель
                          style: TextStyle(
                            fontSize: 14,
                            color: HimsTheme.grayDark,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Количество и цена
                        Row(
                          children: [
                            // Селектор количества
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: HimsTheme.grayLight,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove, size: 20),
                                    onPressed: () {
                                      final currentQty = cartProvider.getQuantity(medicine.id);
                                      if (currentQty > 0) {
                                        cartProvider.updateQuantity(
                                          medicine.id,
                                          currentQty - 1,
                                        );
                                      }
                                    },
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      '${cartProvider.getQuantity(medicine.id)}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add, size: 20),
                                    onPressed: () {
                                      final currentQty = cartProvider.getQuantity(medicine.id);
                                      cartProvider.updateQuantity(
                                        medicine.id,
                                        currentQty + 1,
                                      );
                                    },
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            // Цена
                            if (medicine.price != null)
                              Text(
                                '\$${medicine.price!.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: HimsTheme.black,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // О продукте
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: HimsTheme.primaryBeige,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'About the product',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (medicine.description != null &&
                            medicine.description!.isNotEmpty)
                          Text(
                            medicine.description!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: HimsTheme.grayDark,
                              height: 1.5,
                            ),
                          )
                        else
                          const Text(
                            'Just eat them once-a-day to start to see improvements. Some say they\'re better than candy!',
                            style: TextStyle(
                              fontSize: 14,
                              color: HimsTheme.grayDark,
                              height: 1.5,
                            ),
                          ),


                        // Активные вещества
                        if (medicine.activeSubstances.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          const Text(
                            'Активные вещества',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: medicine.activeSubstances
                                .map(
                                  (substance) => Chip(
                                    label: Text(substance),
                                    backgroundColor: HimsTheme.primaryBeige,
                                  ),
                                )
                                .toList(),
                          ),
                        ],

                        // Дозировка
                        if (medicine.dosage != null &&
                            medicine.dosage!.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          const Text(
                            'Дозировка',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            medicine.dosage!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: HimsTheme.grayDark,
                            ),
                          ),
                        ],

                        // Противопоказания
                        if (medicine.contraindications != null &&
                            medicine.contraindications!.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              const Icon(Icons.warning,
                                  color: HimsTheme.accentRed, size: 20),
                              const SizedBox(width: 8),
                              const Text(
                                'Противопоказания',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            medicine.contraindications!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: HimsTheme.grayDark,
                            ),
                          ),
                        ],

                        // Аналоги
                        const SizedBox(height: 32),
                        const Text(
                          'Аналоги',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (provider.isLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (provider.medicineAnalogs.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: HimsTheme.grayLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                'Аналоги не найдены',
                                style: TextStyle(color: HimsTheme.grayDark),
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: 200,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: provider.medicineAnalogs.length,
                              itemBuilder: (context, index) {
                                final analog = provider.medicineAnalogs[index];
                                return Container(
                                  width: 160,
                                  margin: const EdgeInsets.only(right: 12),
                                  child: HimsMedicineCard(
                                    medicine: analog,
                                    onTap: () {
                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                          builder: (_) => MedicineDetailPage(
                                            medicineId: analog.id,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 100), // Место для кнопки внизу
                      ],
                    ),
                  ),
                ),
      // Кнопка добавления в корзину (внизу экрана)
      bottomNavigationBar: medicine != null
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: HimsTheme.white,
                border: Border(
                  top: BorderSide(
                    color: HimsTheme.grayLight,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      favoritesProvider.isFavorite(medicine.id)
                          ? Icons.favorite
                          : Icons.favorite_border,
                    ),
                    color: favoritesProvider.isFavorite(medicine.id)
                        ? HimsTheme.accentRed
                        : HimsTheme.black,
                    onPressed: () {
                      favoritesProvider.toggleFavorite(medicine.id);
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        cartProvider.addToCart(medicine);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Добавлено в корзину'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: HimsTheme.black,
                        foregroundColor: HimsTheme.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Add to cart',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
