// Supplier order management works against the (local) data layer when Firebase
// is not configured, and no supplier screen overflows on a small viewport.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/models/user.dart';
import 'package:aqualoops_app/screens/supplier/delivery_screen.dart';
import 'package:aqualoops_app/screens/supplier/earnings_screen.dart';
import 'package:aqualoops_app/screens/supplier/order_details.dart';
import 'package:aqualoops_app/screens/supplier/supplier_dashboard.dart';
import 'package:aqualoops_app/screens/supplier/supplier_orders.dart';

import 'load_fonts.dart';

void main() {
  setUpAll(loadRealFonts);

  setUp(() {
    loggedInUser = User(
      uid: 'local-supplier',
      name: 'Ravi Kumar',
      email: 'supplier@aqualoops.in',
      role: Role.supplier,
    );
    orders = [
      Order(
        docId: 'local-test',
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
        customerName: 'Priya Sharma',
        status: 'Placed',
      ),
    ];
  });

  testWidgets('supplier accepts an order and the status is persisted', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: OrderDetails(order: orders.first)),
    );
    await tester.pumpAndSettle();

    expect(find.text('ACCEPT ORDER'), findsOneWidget);
    await tester.ensureVisible(find.text('ACCEPT ORDER'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ACCEPT ORDER'));
    await tester.pumpAndSettle();

    expect(orders.first.status, 'Accepted');
    expect(orders.first.supplierId, 'local-supplier');
    expect(find.text('MARK AS PACKED'), findsOneWidget);
  });

  testWidgets('supplier order list shows only the selected status', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SupplierOrders()));
    await tester.pumpAndSettle();

    expect(find.text('#AQ1001'), findsOneWidget);
    await tester.tap(find.text('Delivered'));
    await tester.pumpAndSettle();
    expect(find.text('No orders found'), findsOneWidget);
  });

  final Map<String, Widget Function()> supplierScreens = {
    'SupplierOrders': () => const SupplierOrders(),
    'OrderDetails': () => OrderDetails(order: orders.first),
    'DeliveryScreen': () => const DeliveryScreen(),
    'EarningsScreen': () => const EarningsScreen(),
    'SupplierDashboard': () => const SupplierDashboard(),
  };

  supplierScreens.forEach((name, build) {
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
