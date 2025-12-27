import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/medicine_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../../core/theme/hims_theme.dart';

/// Карточка лекарства в стиле hims
class HimsMedicineCard extends StatelessWidget {
  final MedicineUiModel medicine;
  final VoidCallback? onTap;

  const HimsMedicineCard({
    super.key,
    required this.medicine,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer2<FavoritesProvider, CartProvider>(
      builder: (context, favoritesProvider, cartProvider, child) {
        final isFavorite = favoritesProvider.isFavorite(medicine.id);
        final isInCart = cartProvider.isInCart(medicine.id);
        final cartQuantity = cartProvider.getQuantity(medicine.id);

        return GestureDetector(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              color: HimsTheme.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: HimsTheme.grayLight,
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Изображение (placeholder)
                Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: HimsTheme.primaryBeige,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                  ),
                  child: const Icon(
                    Icons.medication,
                    size: 60,
                    color: HimsTheme.black,
                  ),
                ),

                // Информация
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        medicine.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: HimsTheme.black,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      if (medicine.price != null)
                        Text(
                          '\$${medicine.price!.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: HimsTheme.black,
                          ),
                        ),
                      const SizedBox(height: 8),

                      // Кнопки действий
                      Row(
                        children: [
                          // Избранное
                          IconButton(
                            icon: Icon(
                              isFavorite ? Icons.favorite : Icons.favorite_border,
                              size: 20,
                              color: isFavorite ? HimsTheme.accentRed : HimsTheme.grayMedium,
                            ),
                            onPressed: () {
                              favoritesProvider.toggleFavorite(medicine.id);
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                          const Spacer(),

                          // Корзина
                          if (isInCart && cartQuantity > 0)
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove, size: 18),
                                  onPressed: () {
                                    cartProvider.updateQuantity(
                                      medicine.id,
                                      cartQuantity - 1,
                                    );
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                                Text(
                                  '$cartQuantity',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add, size: 18),
                                  onPressed: () {
                                    cartProvider.updateQuantity(
                                      medicine.id,
                                      cartQuantity + 1,
                                    );
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            )
                          else
                            IconButton(
                              icon: const Icon(Icons.shopping_cart_outlined, size: 20),
                              onPressed: () {
                                cartProvider.addToCart(medicine);
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                    ],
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

