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