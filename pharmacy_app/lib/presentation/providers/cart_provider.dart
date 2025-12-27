import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'medicine_provider.dart';

/// Элемент корзины
class CartItem {
  final String medicineId;
  final String medicineName;
  final double price;
  int quantity;

  CartItem({
    required this.medicineId,
    required this.medicineName,
    required this.price,
    this.quantity = 1,
  });

  double get total => price * quantity;

  Map<String, dynamic> toJson() => {
        'medicine_id': medicineId,
        'medicine_name': medicineName,
        'price': price,
        'quantity': quantity,
      };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        medicineId: json['medicine_id'] as String,
        medicineName: json['medicine_name'] as String,
        price: (json['price'] as num).toDouble(),
        quantity: json['quantity'] as int? ?? 1,
      );
}

/// Провайдер для управления корзиной
class CartProvider extends ChangeNotifier {
  final SharedPreferences _prefs;
  final List<CartItem> _items = [];

  CartProvider(this._prefs) {
    _loadCart();
  }

  List<CartItem> get items => List.unmodifiable(_items);
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);
  double get totalPrice => _items.fold(0.0, (sum, item) => sum + item.total);

  Future<void> _loadCart() async {
    final cartJson = _prefs.getString('cart');
    if (cartJson != null) {
      try {
        final List<dynamic> items = json.decode(cartJson);
        _items.clear();
        _items.addAll(
          items.map((item) => CartItem.fromJson(item as Map<String, dynamic>)),
        );
        notifyListeners();
      } catch (e) {
        // Ошибка при загрузке, начинаем с пустой корзины
      }
    }
  }

  Future<void> _saveCart() async {
    final cartJson = json.encode(_items.map((item) => item.toJson()).toList());
    await _prefs.setString('cart', cartJson);
  }

  Future<void> addToCart(MedicineUiModel medicine, {int quantity = 1}) async {
    final existingIndex = _items.indexWhere((item) => item.medicineId == medicine.id);

    if (existingIndex >= 0) {
      _items[existingIndex].quantity += quantity;
    } else {
      _items.add(
        CartItem(
          medicineId: medicine.id,
          medicineName: medicine.name,
          price: medicine.price ?? 0.0,
          quantity: quantity,
        ),
      );
    }

    await _saveCart();
    notifyListeners();
  }

  Future<void> removeFromCart(String medicineId) async {
    _items.removeWhere((item) => item.medicineId == medicineId);
    await _saveCart();
    notifyListeners();
  }

  Future<void> updateQuantity(String medicineId, int quantity) async {
    if (quantity <= 0) {
      await removeFromCart(medicineId);
      return;
    }

    final index = _items.indexWhere((item) => item.medicineId == medicineId);
    if (index >= 0) {
      _items[index].quantity = quantity;
      await _saveCart();
      notifyListeners();
    }
  }

  Future<void> clearCart() async {
    _items.clear();
    await _saveCart();
    notifyListeners();
  }

  bool isInCart(String medicineId) {
    return _items.any((item) => item.medicineId == medicineId);
  }

  int getQuantity(String medicineId) {
    final item = _items.firstWhere(
      (item) => item.medicineId == medicineId,
      orElse: () => CartItem(
        medicineId: medicineId,
        medicineName: '',
        price: 0,
        quantity: 0,
      ),
    );
    return item.quantity;
  }
}

