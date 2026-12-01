/// Role constants shared by the whole app.
class Role {
  static const String customer = 'customer';
  static const String admin = 'admin';
  static const String supplier = 'supplier';
}

class User {
  /// Firebase Auth uid / `users` document id ("" when not signed in).
  final String uid;
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role; // customer | admin | supplier
  final String address;

  /// Admins can block a customer from signing in / placing orders.
  final bool blocked;

  User({
    this.uid = '',
    this.id = 0,
    required this.name,
    required this.email,
    this.phone = '',
    this.role = Role.customer,
    this.address = '',
    this.blocked = false,
  });

  bool get isAdmin => role == Role.admin;
  bool get isSupplier => role == Role.supplier;
  bool get isCustomer => role == Role.customer;

  factory User.fromFirestore(String uid, Map<String, dynamic> data) {
    return User(
      uid: uid,
      id: (data['id'] as num?)?.toInt() ?? 0,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      role: data['role'] as String? ?? Role.customer,
      address: data['address'] as String? ?? '',
      blocked: data['blocked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'address': address,
        'blocked': blocked,
      };

  User copyWith({
    String? uid,
    int? id,
    String? name,
    String? email,
    String? phone,
    String? role,
    String? address,
    bool? blocked,
  }) {
    return User(
      uid: uid ?? this.uid,
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      address: address ?? this.address,
      blocked: blocked ?? this.blocked,
    );
  }
}
