enum OrderStatus { pending, inProgress, delivered, cancelled }

enum DeliveryType { delivery, pickup }

class OrderItem {
  final String name;
  final int quantity;
  final double price;

  OrderItem({required this.name, required this.quantity, required this.price});

  double get totalPrice => quantity * price;

  Map<String, dynamic> toJson() {
    return {'name': name, 'quantity': quantity, 'price': price};
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      name: json['name'] as String,
      quantity: json['quantity'] as int,
      price: (json['price'] as num).toDouble(),
    );
  }
}

class OrderHistory {
  final String id;
  final String date;
  final OrderStatus status;
  final List<OrderItem> items;
  final double totalAmount;
  final DeliveryType deliveryType;
  final String? deliveryAddress;
  final String? pickupPoint;

  OrderHistory({
    required this.id,
    required this.date,
    required this.status,
    required this.items,
    required this.totalAmount,
    required this.deliveryType,
    this.deliveryAddress,
    this.pickupPoint,
  });

  OrderHistory copyWith({
    String? id,
    String? date,
    OrderStatus? status,
    List<OrderItem>? items,
    double? totalAmount,
    DeliveryType? deliveryType,
    String? deliveryAddress,
    String? pickupPoint,
  }) {
    return OrderHistory(
      id: id ?? this.id,
      date: date ?? this.date,
      status: status ?? this.status,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      deliveryType: deliveryType ?? this.deliveryType,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      pickupPoint: pickupPoint ?? this.pickupPoint,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'status': status.name,
      'items': items.map((item) => item.toJson()).toList(),
      'totalAmount': totalAmount,
      'deliveryType': deliveryType.name,
      'deliveryAddress': deliveryAddress,
      'pickupPoint': pickupPoint,
    };
  }

  factory OrderHistory.fromJson(Map<String, dynamic> json) {
    return OrderHistory(
      id: json['id'] as String,
      date: json['date'] as String,
      status: OrderStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => OrderStatus.pending,
      ),
      items: (json['items'] as List<dynamic>)
          .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      totalAmount: (json['totalAmount'] as num).toDouble(),
      deliveryType: DeliveryType.values.firstWhere(
        (e) => e.name == json['deliveryType'],
        orElse: () => DeliveryType.delivery,
      ),
      deliveryAddress: json['deliveryAddress'] as String?,
      pickupPoint: json['pickupPoint'] as String?,
    );
  }

  String get statusText {
    switch (status) {
      case OrderStatus.pending:
        return 'Ожидает';
      case OrderStatus.inProgress:
        return 'В пути';
      case OrderStatus.delivered:
        return 'Доставлен';
      case OrderStatus.cancelled:
        return 'Отменен';
    }
  }

  String get deliveryTypeText {
    switch (deliveryType) {
      case DeliveryType.delivery:
        return 'Доставка';
      case DeliveryType.pickup:
        return 'Самовывоз';
    }
  }

  String get deliveryInfo {
    if (deliveryType == DeliveryType.delivery && deliveryAddress != null) {
      return deliveryAddress!;
    } else if (deliveryType == DeliveryType.pickup && pickupPoint != null) {
      return pickupPoint!;
    } else {
      return deliveryTypeText;
    }
  }
}
