import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:aqualoops_app/models/product.dart';

class Order {
  /// Firestore document id ("" until saved).
  final String docId;
  final String id; // human readable "#AQ1001"
  final DateTime date;
  final List<CartOrderItem> items;
  final double total;
  final String address;
  final String paymentMethod;
  final String
      status; // Placed | Accepted | Packed | Out for Delivery | Delivered

  /// Firebase uid of the customer who placed the order.
  final String userId;
  final String customerName;
  final String customerPhone;
  final String supplierId;
  final String deliveryNote;

  Order({
    this.docId = '',
    required this.id,
    required this.date,
    required this.items,
    required this.total,
    required this.address,
    required this.paymentMethod,
    this.status = 'Placed',
    this.userId = '',
    this.customerName = '',
    this.customerPhone = '',
    this.supplierId = '',
    this.deliveryNote = '',
  });

  bool get isDelivered => status == 'Delivered';

  factory Order.fromFirestore(String docId, Map<String, dynamic> data) {
    final rawItems = (data['items'] as List<dynamic>? ?? const []);
    return Order(
      docId: docId,
      id: data['id'] as String? ?? '#$docId',
      date: _toDate(data['date']),
      items: rawItems
          .map((raw) => CartOrderItem.fromFirestore(
              Map<String, dynamic>.from(raw as Map)))
          .toList(),
      total: (data['total'] as num?)?.toDouble() ?? 0,
      address: data['address'] as String? ?? '',
      paymentMethod: data['paymentMethod'] as String? ?? '',
      status: data['status'] as String? ?? 'Placed',
      userId: data['userId'] as String? ?? '',
      customerName: data['customerName'] as String? ?? '',
      customerPhone: data['customerPhone'] as String? ?? '',
      supplierId: data['supplierId'] as String? ?? '',
      deliveryNote: data['deliveryNote'] as String? ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'date': Timestamp.fromDate(date),
        'items': items.map((e) => e.toFirestore()).toList(),
        'total': total,
        'address': address,
        'paymentMethod': paymentMethod,
        'status': status,
        'userId': userId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'supplierId': supplierId,
        'deliveryNote': deliveryNote,
      };

  static DateTime _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    return DateTime.now();
  }

  Order copyWith({
    String? docId,
    String? id,
    DateTime? date,
    List<CartOrderItem>? items,
    double? total,
    String? address,
    String? paymentMethod,
    String? status,
    String? userId,
    String? customerName,
    String? customerPhone,
    String? supplierId,
    String? deliveryNote,
  }) {
    return Order(
      docId: docId ?? this.docId,
      id: id ?? this.id,
      date: date ?? this.date,
      items: items ?? this.items,
      total: total ?? this.total,
      address: address ?? this.address,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      userId: userId ?? this.userId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      supplierId: supplierId ?? this.supplierId,
      deliveryNote: deliveryNote ?? this.deliveryNote,
    );
  }
}

class CartOrderItem {
  final Product product;
  final int quantity;

  CartOrderItem({required this.product, required this.quantity});

  factory CartOrderItem.fromFirestore(Map<String, dynamic> data) {
    return CartOrderItem(
      product: Product.fromFirestore(
        data['docId'] as String? ?? '',
        Map<String, dynamic>.from(data['product'] as Map? ?? const {}),
      ),
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'docId': product.docId,
        'product': product.toFirestore(),
        'quantity': quantity,
      };
}
