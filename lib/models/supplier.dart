class Supplier {
  /// Firestore document id ("" until saved).
  final String id;
  final String name;
  final String route;
  final String phone;
  final String email;
  final String vehicle;
  final double earnings;
  bool available;

  /// Firebase uid linked to this supplier profile ("" when not linked).
  final String userId;

  Supplier({
    this.id = '',
    required this.name,
    required this.route,
    required this.phone,
    this.email = '',
    this.vehicle = '',
    this.earnings = 0,
    this.available = true,
    this.userId = '',
  });

  factory Supplier.fromFirestore(String docId, Map<String, dynamic> data) {
    return Supplier(
      id: docId,
      name: data['name'] as String? ?? '',
      route: data['route'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      vehicle: data['vehicle'] as String? ?? '',
      earnings: (data['earnings'] as num?)?.toDouble() ?? 0,
      available: data['available'] as bool? ?? true,
      userId: data['userId'] as String? ?? '',
    );
  }

  Supplier copyWithId(String docId) => Supplier(
        id: docId,
        name: name,
        route: route,
        phone: phone,
        email: email,
        vehicle: vehicle,
        earnings: earnings,
        available: available,
        userId: userId,
      );

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'route': route,
        'phone': phone,
        'email': email,
        'vehicle': vehicle,
        'earnings': earnings,
        'available': available,
        'userId': userId,
      };
}
