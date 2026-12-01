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