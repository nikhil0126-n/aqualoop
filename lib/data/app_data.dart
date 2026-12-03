import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart';

import 'package:aqualoops_app/models/cart.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/models/supplier.dart';
import 'package:aqualoops_app/models/user.dart';
import 'package:aqualoops_app/services/notification_service.dart';

// ============================================================================
// Single source of truth for the app.
//
// The globals below keep the exact same shape the screens already use, so
// every screen keeps compiling, but every mutation is also written to
// Firestore:
//
//   users/{uid}              profile + role
//   users/{uid}/cart/{docId} the signed-in customer's cart
//   products                 catalogue (admin CRUD)
//   orders                   all orders (customer / admin / supplier views)
//   suppliers                supplier directory
//   settings/app             app wide key/value settings
//   notifications/{docId}    per-user notifications
//
// Reads are cached in these globals; writes go to Firestore immediately and
// refresh the cache from the server response.
// ============================================================================

// ----------------------------- LOGGED IN USER ------------------------------
User? loggedInUser;

// --------------------------------- PRODUCTS --------------------------------
List<Product> allProducts = [];

// ----------------------------------- CART ----------------------------------
List<CartItem> cartItems = [];

// ---------------------------------- ORDERS ---------------------------------
List<Order> orders = [];

// -------------------------------- SUPPLIERS --------------------------------
List<Supplier> suppliers = [];

// ------------------------------- NOTIFICATIONS -----------------------------
List<Map<String, dynamic>> notifications = [];

/// Live listener that turns new Firestore notifications into Android alerts.
StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notificationSub;
final Set<String> _seenNotificationIds = <String>{};

// --------------------------------- SETTINGS --------------------------------
Map<String, dynamic> appSettings = <String, dynamic>{};

/// Admins can switch order notifications off from Settings.
bool get notificationsEnabled => appSettings['notificationsEnabled'] != false;

/// Currency symbol configured in Settings (`₹` by default).
String get currencySymbol {
  final value = appSettings['currency'];
  return value is String && value.isNotEmpty ? value : '₹';
}

/// Distinct categories present in the current catalogue. Screens use this so
/// filters/tabs always reflect the real products instead of a fixed list.
List<String> get productCategories {
  final categories = <String>{};
  for (final product in allProducts) {
    final category = product.category.trim();
    if (category.isNotEmpty) categories.add(category);
  }
  final sorted = categories.toList()..sort();
  return sorted.isEmpty ? const ['20L', '1L', '500ml', '5L'] : sorted;
}

/// Options for the admin product form: every existing category plus the common
/// defaults, so admins can also introduce a brand-new category.
List<String> get categoryOptions {
  final options = <String>{...productCategories, '20L', '1L', '500ml', '5L'};
  final list = options.toList()..sort();
  return list;
}

// Firestore handles.
FirebaseFirestore get _db => FirebaseFirestore.instance;

/// True only after Firebase.initializeApp succeeded. Guards every read/write
/// so the app (and the widget tests) still work without a Firebase project.
bool get _ready => Firebase.apps.isNotEmpty;

String get _uid {
  if (!_ready) return '';
  try {
    return fb.FirebaseAuth.instance.currentUser?.uid ?? '';
  } catch (_) {
    return '';
  }
}

CollectionReference<Map<String, dynamic>> get _productsCol =>
    _db.collection('products');
CollectionReference<Map<String, dynamic>> get _ordersCol =>
    _db.collection('orders');
CollectionReference<Map<String, dynamic>> get _suppliersCol =>
    _db.collection('suppliers');
CollectionReference<Map<String, dynamic>> get _usersCol =>
    _db.collection('users');
CollectionReference<Map<String, dynamic>> get _settingsCol =>
    _db.collection('settings');

DocumentReference<Map<String, dynamic>> _cartDoc(Product product) {
  final key = product.docId.isNotEmpty ? product.docId : 'p${product.id}';
  return _usersCol.doc(_uid).collection('cart').doc(key);
}

CollectionReference<Map<String, dynamic>> get _cartCol =>
    _usersCol.doc(_uid).collection('cart');

CollectionReference<Map<String, dynamic>> get _notificationsCol =>
    _usersCol.doc(_uid).collection('notifications');

CollectionReference<Map<String, dynamic>> get _addressesCol =>
    _usersCol.doc(_uid).collection('addresses');

// ============================================================================
// START-UP / REFRESH
// ============================================================================

/// Loads everything the app needs after Firebase is initialised.
/// Never throws: when Firestore is unreachable the app falls back to the
/// bundled demo catalogue so the UI still works.
Future<void> loadAppData() async {
  if (!_ready) {
    allProducts = _demoProducts();
    suppliers = _demoSuppliers();
    appSettings = _defaultSettings();
    return;
  }
  // Orders, cart and notifications are per-user and blocked by the rules
  // until sign-in. Skip them here so startup never triggers PERMISSION_DENIED;
  // every login/sign-up screen calls loadAppData() again after auth succeeds.
  final signedIn = _uid.isNotEmpty;
  await Future.wait([
    loadProducts(),
    loadSuppliers(),
    loadSettings(),
    if (signedIn) loadOrders(),
    if (signedIn) loadCart(),
    if (signedIn) loadNotifications(),
  ]);
  if (signedIn) await startNotificationListener();
}

Future<void> loadProducts() async {
  if (!_ready) {
    if (allProducts.isEmpty) allProducts = _demoProducts();
    return;
  }
  try {
    final snap = await _productsCol.get();
    final loaded = snap.docs
        .map((d) => Product.fromFirestore(d.id, d.data()))
        .toList();
    loaded.sort((a, b) => a.id.compareTo(b.id));
    if (loaded.isNotEmpty) {
      allProducts = loaded;
      return;
    }
    // Only an admin populates a brand-new catalogue. Everyone else sees the
    // bundled starter list locally until the admin has added real products.
    if (loggedInUser?.isAdmin == true) {
      await seedProducts();
    } else {
      allProducts = _demoProducts();
    }
  } catch (_) {
    if (allProducts.isEmpty) allProducts = _demoProducts();
  }
}

/// Writes the demo catalogue into Firestore (used the very first time).
Future<void> seedProducts() async {
  final demo = _demoProducts();
  if (!_ready) {
    allProducts = demo;
    return;
  }
  final batch = _db.batch();
  for (final product in demo) {
    final ref = _productsCol.doc();
    batch.set(ref, {
      ...product.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
  try {
    await batch.commit();
    allProducts = demo;
  } catch (_) {
    allProducts = demo;
  }
}

Future<void> loadOrders() async {
  if (!_ready) return;
  try {
    final snap = await _ordersCol.orderBy('date', descending: true).get();
    orders = snap.docs
        .map((d) => Order.fromFirestore(d.id, d.data()))
        .toList();
  } catch (_) {
    // Keep whatever we already have (offline / rules not deployed yet).
  }
}

Future<void> loadSuppliers() async {
  if (!_ready) {
    if (suppliers.isEmpty) suppliers = _demoSuppliers();
    return;
  }
  try {
    final snap = await _suppliersCol.get();
    suppliers = snap.docs
        .map((d) => Supplier.fromFirestore(d.id, d.data()))
        .toList();
  } catch (_) {
    if (suppliers.isEmpty) suppliers = _demoSuppliers();
  }
}

Future<void> loadNotifications() async {
  if (!_ready || _uid.isEmpty) {
    notifications = [];
    return;
  }
  try {
    final snap = await _notificationsCol
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    notifications = snap.docs.map((d) {
      final data = d.data();
      return {'docId': d.id, ...data};
    }).toList();
  } catch (_) {
    notifications = [];
  }
}

/// Saved delivery addresses of the signed-in user.
Future<List<Map<String, String>>> loadAddresses() async {
  if (!_ready || _uid.isEmpty) return [];
  try {
    final snap = await _addressesCol.get();
    final list = snap.docs.map((d) {
      final data = d.data();
      return <String, String>{
        'title': data['title'] as String? ?? 'Other',
        'address': data['address'] as String? ?? '',
      };
    }).toList();
    list.sort((a, b) => a['title']!.compareTo(b['title']!));
    return list;
  } catch (_) {
    return [];
  }
}

/// Persists one address in `users/{uid}/addresses`.
Future<void> saveAddress(String title, String value) async {
  if (!_ready || _uid.isEmpty) return;
  final key = title.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
  final ref = _addressesCol.doc(key);
  final existing = await ref.get();
  final data = <String, dynamic>{
    'title': title.trim(),
    'address': value.trim(),
    'updatedAt': FieldValue.serverTimestamp(),
  };
  if (!existing.exists) data['createdAt'] = FieldValue.serverTimestamp();
  await ref.set(data, SetOptions(merge: true));
}

/// Starts watching the signed-in user's notifications and shows each new one
/// in the Android notification shade. Existing notifications are seeded so
/// they are not repeated after a login.
Future<void> startNotificationListener() async {
  if (!_ready || _uid.isEmpty) return;
  await stopNotificationListener();
  try {
    _seenNotificationIds.addAll(
      notifications
          .map((n) => n['docId'] as String? ?? '')
          .where((id) => id.isNotEmpty),
    );
    _notificationSub = _notificationsCol
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .listen(
      (snap) {
        for (final change in snap.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final id = change.doc.id;
          if (_seenNotificationIds.contains(id)) continue;
          _seenNotificationIds.add(id);
          final data = change.doc.data();
          if (data == null) continue;
          NotificationService.instance.show(
            title: '${data['title'] ?? 'AquaLoop'}',
            body: '${data['body'] ?? ''}',
            payload: '${data['orderId'] ?? ''}',
          );
        }
      },
      onError: (_) {
        // Firestore stream errors are best-effort; keep the app usable.
      },
    );
  } catch (_) {
    // Notifications are optional; never break login if this fails.
  }
}

/// Stops watching notifications (called on sign-out).
Future<void> stopNotificationListener() async {
  await _notificationSub?.cancel();
  _notificationSub = null;
  _seenNotificationIds.clear();
}

// ============================================================================
// PRODUCTS (admin CRUD + customer browsing)
// ============================================================================

Future<String> addProduct(Product product) async {
  if (!_ready) {
    allProducts = [...allProducts, product];
    allProducts.sort((a, b) => a.id.compareTo(b.id));
    return 'local-${product.id}';
  }
  final ref = await _productsCol.add({
    ...product.toFirestore(),
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
  allProducts = [...allProducts, product.copyWith(docId: ref.id)];
  allProducts.sort((a, b) => a.id.compareTo(b.id));
  return ref.id;
}

Future<void> updateProduct(Product product) async {
  final docId = product.docId;
  if (docId.isEmpty) return;
  if (_ready) {
    await _productsCol.doc(docId).update({
      ...product.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
  allProducts = [
    for (final p in allProducts) p.docId == docId ? product : p,
  ];
}

Future<void> deleteProduct(Product product) async {
  final docId = product.docId;
  if (docId.isEmpty) return;
  if (_ready) await _productsCol.doc(docId).delete();
  allProducts = allProducts.where((p) => p.docId != docId).toList();
}

/// Next id to show in the "add product" form.
int nextProductId() {
  var max = 0;
  for (final p in allProducts) {
    if (p.id > max) max = p.id;
  }
  return max + 1;
}

// ============================================================================
// CART  (persisted per signed-in user)
// ============================================================================

double getCartTotal() {
  double amount = 0;
  for (CartItem item in cartItems) {
    amount += item.product.price * item.quantity;
  }
  return amount;
}

/// Adds a product to the cart. If it is already there the quantity grows.
/// The Firestore write is fire-and-forget so the UI stays instant.
void addToCart(Product product, int quantity) {
  var found = false;
  for (CartItem item in cartItems) {
    if (item.product.id == product.id) {
      item.quantity += quantity;
      found = true;
      break;
    }
  }
  if (!found) {
    cartItems = [...cartItems, CartItem(product: product, quantity: quantity)];
  }
  _persistCart(product);
}

void _persistCart(Product product) {
  if (_uid.isEmpty) return;
  final match = cartItems
      .where((item) => item.product.id == product.id)
      .toList(growable: false);
  try {
    if (match.isEmpty) {
      _cartDoc(product).delete();
    } else {
      _cartDoc(product).set({
        'docId': product.docId,
        'product': product.toFirestore(),
        'quantity': match.first.quantity,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  } catch (_) {
    // Offline: local cache already reflects the change.
  }
}

void increaseQuantity(int index) {
  cartItems[index].quantity++;
  _persistCart(cartItems[index].product);
}

void decreaseQuantity(int index) {
  if (cartItems[index].quantity > 1) {
    cartItems[index].quantity--;
    _persistCart(cartItems[index].product);
  }
}

void removeFromCart(int index) {
  final item = cartItems.removeAt(index);
  _persistCart(item.product);
}

Future<void> clearCart() async {
  final removed = List<CartItem>.from(cartItems);
  cartItems = [];
  if (_uid.isEmpty) return;
  try {
    final batch = _db.batch();
    for (final item in removed) {
      batch.delete(_cartDoc(item.product));
    }
    await batch.commit();
  } catch (_) {
    // Ignore: local state is already cleared.
  }
}

/// Loads the cart of the signed-in user from Firestore.
Future<void> loadCart() async {
  if (!_ready || _uid.isEmpty) {
    if (!_ready) cartItems = [];
    return;
  }
  try {
    final snap = await _cartCol.get();
    cartItems = snap.docs.map((d) {
      final data = d.data();
      return CartItem(
        product: Product.fromFirestore(
          data['docId'] as String? ?? d.id,
          Map<String, dynamic>.from(data['product'] as Map? ?? const {}),
        ),
        quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      );
    }).toList();
  } catch (_) {
    cartItems = [];
  }
}

// ============================================================================
// ORDERS
// ============================================================================

/// Creates an order in Firestore, returns its document id.
Future<String> placeOrder({
  required List<CartOrderItem> items,
  required double total,
  required String address,
  required String paymentMethod,
  String customerName = '',
  String customerPhone = '',
}) async {
  final localId = '#AQ${1001 + orders.length}';
  if (!_ready) {
    // No Firebase yet: keep the order locally so the flow completes.
    final localOrder = Order(
      docId: 'local-${orders.length}',
      id: localId,
      date: DateTime.now(),
      items: items,
      total: total,
      address: address,
      paymentMethod: paymentMethod,
      customerName: customerName.isNotEmpty
          ? customerName
          : (loggedInUser?.name ?? ''),
      customerPhone: customerPhone.isNotEmpty
          ? customerPhone
          : (loggedInUser?.phone ?? ''),
    );
    orders = [localOrder, ...orders];
    return localOrder.docId;
  }

  final docRef = _ordersCol.doc();
  // Derive the human-readable number from the unique Firestore document id so
  // concurrent checkouts cannot end up with the same "#AQ1001" label.
  final cleanId = docRef.id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();
  final suffix = cleanId.length >= 6
      ? cleanId.substring(0, 6)
      : cleanId.padRight(6, '0');
  final firestoreId = '#AQ$suffix';
  final order = Order(
    docId: docRef.id,
    id: firestoreId,
    date: DateTime.now(),
    items: items,
    total: total,
    address: address,
    paymentMethod: paymentMethod,
    userId: _uid,
    customerName: customerName.isNotEmpty
        ? customerName
        : (loggedInUser?.name ?? ''),
    customerPhone: customerPhone.isNotEmpty
        ? customerPhone
        : (loggedInUser?.phone ?? ''),
  );

  if (appSettings['maintenanceMode'] == true) {
    throw Exception('Ordering is temporarily unavailable. Please try again later.');
  }

  // Persist first; never report success for an order that was not saved.
  await docRef.set({
    ...order.toFirestore(),
    'date': FieldValue.serverTimestamp(),
    'createdAt': FieldValue.serverTimestamp(),
  });
  orders = [order, ...orders];
  await _createNotification(
    title: 'Order ${order.id} placed',
    body: 'We have received your order and will start processing it.',
    orderId: order.id,
  );
  return docRef.id;
}

Future<void> updateOrderStatus({
  required String docId,
  required String status,
  String supplierId = '',
  String? deliveryNote,
}) async {
  final data = <String, dynamic>{
    'status': status,
    'updatedAt': FieldValue.serverTimestamp(),
  };
  if (supplierId.isNotEmpty) data['supplierId'] = supplierId;
  if (deliveryNote != null) data['deliveryNote'] = deliveryNote;

  if (_ready && !docId.startsWith('local-')) {
    await _ordersCol.doc(docId).update(data);
  }

  orders = [
    for (final o in orders)
      if (o.docId == docId)
        o.copyWith(
          status: status,
          supplierId: supplierId.isNotEmpty ? supplierId : o.supplierId,
          deliveryNote: deliveryNote ?? o.deliveryNote,
        )
      else
        o,
  ];
}

/// Orders belonging to the signed-in customer.
List<Order> get myOrders => orders.where((o) => o.userId == _uid).toList();

// ============================================================================
// SUPPLIER HELPERS
// ============================================================================

/// Identity stored on an order when a supplier accepts it.
String get currentSupplierKey {
  final user = loggedInUser;
  if (user == null) return '';
  return user.uid.isNotEmpty ? user.uid : user.email;
}

/// Directory entry for the signed-in supplier, when one exists.
Supplier? get currentSupplierProfile {
  final user = loggedInUser;
  if (user == null) return null;
  for (final s in suppliers) {
    if (user.uid.isNotEmpty && s.userId == user.uid) return s;
    if (user.email.isNotEmpty && s.email.toLowerCase() == user.email.toLowerCase()) {
      return s;
    }
  }
  return null;
}

/// Orders a supplier can act on: unassigned ones they can claim, plus their
/// own. An unavailable supplier only sees orders already assigned to them.
List<Order> get supplierOrders {
  final key = currentSupplierKey;
  final profile = currentSupplierProfile;
  if (profile != null && !profile.available) {
    return orders.where((o) => o.supplierId == key).toList();
  }
  return orders.where((o) => o.supplierId.isEmpty || o.supplierId == key).toList();
}

/// The next state in the delivery lifecycle, or null when already delivered.
String? nextOrderStatus(String status) {
  const steps = ['Placed', 'Accepted', 'Packed', 'Out for Delivery', 'Delivered'];
  final index = steps.indexOf(status);
  if (index < 0 || index >= steps.length - 1) return null;
  return steps[index + 1];
}

/// A supplier earns the admin-configured delivery fee per completed order.
double get deliveryFee {
  final value = appSettings['deliveryCharge'];
  return value is num ? value.toDouble() : 10;
}

/// Delivery charge for a cart, honouring the admin's free-delivery threshold.
double deliveryChargeFor(double subtotal) {
  final freeAbove = appSettings['freeDeliveryAbove'];
  final threshold = freeAbove is num ? freeAbove.toDouble() : double.infinity;
  return subtotal >= threshold ? 0 : deliveryFee;
}

/// Item subtotal of an order, excluding delivery charge.
double orderSubtotal(Order order) => order.items.fold<double>(
      0,
      (total, item) => total + item.product.price * item.quantity,
    );

/// A supplier is paid the charge that was actually due for the order, so
/// free-delivery orders do not inflate earnings.
double orderEarning(Order order) =>
    order.isDelivered ? deliveryChargeFor(orderSubtotal(order)) : 0;

double sumEarnings(Iterable<Order> source) =>
    source.fold<double>(0, (total, order) => total + orderEarning(order));

/// Earnings for one directory supplier, derived from the orders they delivered
/// (the stored `earnings` field is only a legacy cache and is not trusted).
double earningsForSupplier(Supplier supplier) {
  final keys = <String>{
    if (supplier.userId.isNotEmpty) supplier.userId,
    if (supplier.email.isNotEmpty) supplier.email,
  };
  if (keys.isEmpty) return 0;
  return sumEarnings(
    orders.where((order) => keys.contains(order.supplierId)),
  );
}

// ============================================================================
// SUPPLIERS (admin CRUD)
// ============================================================================

Future<String> addSupplier(Supplier supplier) async {
  if (!_ready) {
    final local = supplier.copyWithId('local-${suppliers.length + 1}');
    suppliers = [...suppliers, local];
    return local.id;
  }
  final ref = await _suppliersCol.add({
    ...supplier.toFirestore(),
    'createdAt': FieldValue.serverTimestamp(),
  });
  suppliers = [...suppliers, supplier.copyWithId(ref.id)];
  return ref.id;
}

/// Links a newly registered supplier login to an admin-created directory
/// entry with the same email, or creates the entry when none exists.
Future<void> linkSupplierAccount({
  required String email,
  required String uid,
  required String name,
  required String phone,
  required String route,
}) async {
  int index = -1;
  for (int i = 0; i < suppliers.length; i++) {
    if (suppliers[i].email.toLowerCase() == email.toLowerCase()) {
      index = i;
      break;
    }
  }
  if (index >= 0) {
    final existing = suppliers[index];
    await updateSupplier(
      Supplier(
        id: existing.id,
        name: name.isNotEmpty ? name : existing.name,
        route: route.isNotEmpty ? route : existing.route,
        phone: phone.isNotEmpty ? phone : existing.phone,
        email: existing.email,
        vehicle: existing.vehicle,
        earnings: existing.earnings,
        available: existing.available,
        userId: uid,
      ),
    );
    return;
  }
  await addSupplier(
    Supplier(
      name: name,
      route: route,
      phone: phone,
      email: email,
      userId: uid,
    ),
  );
}

Future<void> updateSupplier(Supplier supplier) async {
  if (supplier.id.isEmpty) return;
  if (_ready && !supplier.id.startsWith('local-')) {
    await _suppliersCol.doc(supplier.id).update(supplier.toFirestore());
  }
  suppliers = [
    for (final s in suppliers) s.id == supplier.id ? supplier : s,
  ];
}

/// Removes a supplier from the directory and blocks its login.
///
/// The Firebase Auth account cannot be deleted from the client (that needs

/// the Admin SDK), so the profile is blocked instead. This also avoids the
/// profile being recreated as a customer on the next sign-in.

/// the Admin SDK). Marking the profile as blocked prevents that login from
/// being used, and avoids the profile being recreated as a customer on the
/// next sign-in.

Future<void> deleteSupplier(String docId) async {
  if (docId.isEmpty) return;
  final matches = suppliers.where((s) => s.id == docId).toList();
  final supplier = matches.isEmpty ? null : matches.first;
  if (_ready && !docId.startsWith('local-')) {
    if (supplier?.userId.isNotEmpty == true) {
      try {
        await _usersCol.doc(supplier!.userId).update({
          'blocked': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Profile may already be gone; directory removal still proceeds.
      }
    }
    await _suppliersCol.doc(docId).delete();
  }
  suppliers = suppliers.where((s) => s.id != docId).toList();
}

// ============================================================================
// NOTIFICATIONS
// ============================================================================

Future<void> _createNotification({
  required String title,
  required String body,
  String orderId = '',
  String type = 'info',
}) async {
  if (!_ready || _uid.isEmpty || !notificationsEnabled) return;
  try {
    await _notificationsCol.add({
      'title': title,
      'body': body,
      'orderId': orderId,
      'type': type,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await loadNotifications();
  } catch (_) {
    // Notifications are best-effort.
  }
}

Future<void> notifyOrderStatus(Order order, String status) async {
  if (!_ready || order.userId.isEmpty || !notificationsEnabled) return;
  try {
    await _usersCol
        .doc(order.userId)
        .collection('notifications')
        .add({
      'title': 'Order ${order.id} $status',
      'body': _statusMessage(status),
      'orderId': order.id,
      'type': 'order',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  } catch (_) {
    // Best-effort.
  }
}

String _statusMessage(String status) {
  switch (status) {
    case 'Accepted':
      return 'Your order has been accepted and is being prepared.';
    case 'Packed':
      return 'Your order has been packed and is ready for delivery.';
    case 'Out for Delivery':
      return 'Your order is out for delivery.';
    case 'Delivered':
      return 'Your order has been delivered. Enjoy!';
    default:
      return 'Your order status changed to $status.';
  }
}

Future<void> markNotificationRead(String docId) async {
  if (!_ready || _uid.isEmpty || docId.isEmpty) return;
  try {
    await _notificationsCol.doc(docId).update({'read': true});
    notifications = [
      for (final n in notifications)
        if (n['docId'] == docId)
          {
            ...n,
            'read': true,
          }
        else
          n,
    ];
  } catch (_) {
    // Ignore.
  }
}

Future<void> clearNotifications() async {
  if (!_ready || _uid.isEmpty) {
    notifications = [];
    return;
  }
  try {
    final snap = await _notificationsCol.get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  } catch (_) {
    // Ignore.
  }
  notifications = [];
}

// ============================================================================
// SETTINGS (admin managed key/value document)
// ============================================================================

Future<Map<String, dynamic>> loadSettings() async {
  Map<String, dynamic> data = _defaultSettings();
  if (_ready) {
    try {
      final doc = await _settingsCol.doc('app').get();
      if (doc.exists && doc.data() != null) data = doc.data()!;
    } catch (_) {
      // Fall through to defaults.
    }
  }
  // Stored values win; any missing keys fall back to defaults so older docs
  // keep working when new settings are introduced.
  appSettings = {..._defaultSettings(), ...data};
  return appSettings;
}

Map<String, dynamic> _defaultSettings() => {
      'appName': 'AquaLoop',
      'deliveryCharge': 10.0,
      'freeDeliveryAbove': 299.0,
      'supportEmail': 'support@aqualoops.in',
      'supportPhone': '+91 98765 43210',
      'storeAddress':
          '12, Scheme No. 78, Vijay Nagar, Indore, MP 452010',
      'paymentMethods': 'Cash on Delivery',
      'currency': '₹',
      'maintenanceMode': false,
      'notificationsEnabled': true,
    };

Future<void> saveSettings(Map<String, dynamic> data) async {
  appSettings = {...appSettings, ...data};
  if (!_ready) return;
  await _settingsCol.doc('app').set({
    ...data,
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}

// ============================================================================
// DEMO FALLBACK DATA (used before Firestore is connected / when offline)
// ============================================================================

List<Product> _demoProducts() => [
      Product(
        docId: 'demo-1',
        id: 1,
        name: '20L Mineral Water',
        description: 'Pure mineral water for your daily needs.',
        price: 30,
        image: '',
        stock: 100,
        category: '20L',
        rating: 4.8,
      ),
      Product(
        docId: 'demo-2',
        id: 2,
        name: '1L Water Bottle',
        description: 'Fresh drinking water in a convenient bottle.',
        price: 20,
        image: '',
        stock: 150,
        category: '1L',
        rating: 4.7,
      ),
      Product(
        docId: 'demo-3',
        id: 3,
        name: '500ml Water Bottle',
        description: 'Fresh and pure drinking water.',
        price: 10,
        image: '',
        stock: 200,
        category: '500ml',
        rating: 4.6,
      ),
      Product(
        docId: 'demo-4',
        id: 4,
        name: '20L Premium Water',
        description: 'Premium quality drinking water.',
        price: 40,
        image: '',
        stock: 80,
        category: '20L',
        rating: 4.9,
      ),
      Product(
        docId: 'demo-5',
        id: 5,
        name: '5L Water Can',
        description: 'Handy can for homes and offices.',
        price: 25,
        image: '',
        stock: 120,
        category: '5L',
        rating: 4.5,
      ),
    ];

List<Supplier> _demoSuppliers() => [
      Supplier(
        id: 'demo-s1',
        name: 'Ravi Kumar',
        route: 'Route A - Downtown',
        phone: '9876501111',
        email: 'ravi@aqualoops.in',
        vehicle: 'KA-01-1234',
        earnings: 4200,
      ),
      Supplier(
        id: 'demo-s2',
        name: 'Suresh Babu',
        route: 'Route B - Uptown',
        phone: '9876502222',
        email: 'suresh@aqualoops.in',
        vehicle: 'KA-02-5678',
        earnings: 3150,
      ),
    ];
