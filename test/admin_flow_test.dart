// Admin screens stay usable without Firebase and never overflow on a small
// viewport. Reports aggregate real orders from the data layer.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/screens/admin/add_product_screen.dart';
import 'package:aqualoops_app/screens/admin/add_supplier_screen.dart';
import 'package:aqualoops_app/screens/admin/admin_dashboard.dart';
import 'package:aqualoops_app/screens/admin/customers_screen.dart';
import 'package:aqualoops_app/screens/admin/products_screen.dart';
import 'package:aqualoops_app/screens/admin/reports_screen.dart';
import 'package:aqualoops_app/screens/admin/settings_screen.dart';
import 'package:aqualoops_app/screens/admin/suppliers_screen.dart';

import 'load_fonts.dart';

void main() {
  setUpAll(loadRealFonts);

  setUp(() {
    loggedInUser = null;
    orders = [
      Order(
        docId: 'local-report',
        id: '#AQ1001',
        date: DateTime.now(),
        items: [
          CartOrderItem(
            product: Product(
              docId: 'test-1',
              id: 1,
              name: '20L Mineral Water',
              description: 'Water',
              price: 30,
              image: '',
              stock: 10,
              category: '20L',
            ),
            quantity: 2,
          ),
        ],
        total: 70,
        address: 'Indiranagar, Bengaluru',
        paymentMethod: 'Cash on Delivery',
      ),
    ];
    allProducts = [
      Product(
        docId: 'test-1',
        id: 1,
        name: '20L Mineral Water',
        description: 'Water',
        price: 30,
        image: '',
        stock: 10,
        category: '20L',
      ),
    ];
  });

  testWidgets('reports show revenue and units from real orders', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReportsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('₹70'), findsWidgets);
    expect(find.text('2 units'), findsOneWidget);
  });

  final Map<String, Widget Function()> adminScreens = {
    'AdminDashboard': () => const AdminDashboard(),
    'CustomersScreen': () => const CustomersScreen(),
    'ProductsScreen': () => const ProductsScreen(),
    'AddProductScreen': () => const AddProductScreen(),
    'SuppliersScreen': () => const SuppliersScreen(),
    'AddSupplierScreen': () => const AddSupplierScreen(),
    'ReportsScreen': () => const ReportsScreen(),
    'SettingsScreen': () => const SettingsScreen(),
  };

  adminScreens.forEach((name, build) {
    testWidgets('$name fits a small screen', (tester) async {
      tester.view.physicalSize = const Size(360, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(home: build()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$name overflowed');
    });
  });
}
