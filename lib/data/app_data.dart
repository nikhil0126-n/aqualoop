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