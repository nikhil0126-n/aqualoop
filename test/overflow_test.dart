// Guards against the yellow/black "BOTTOM OVERFLOWED" stripes.
//
// Every screen is pumped at a short viewport (the size you get when the
// keyboard is open) and must lay out without throwing.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/screens/auth/forgot_password_screen.dart';
import 'package:aqualoops_app/screens/auth/login_screen.dart';
import 'package:aqualoops_app/screens/auth/otp_screen.dart';
import 'package:aqualoops_app/screens/auth/register_screen.dart';
import 'package:aqualoops_app/screens/auth/set_new_password_screen.dart';
import 'package:aqualoops_app/screens/auth/splash_screen.dart';
import 'package:aqualoops_app/screens/customer/address_screen.dart';
import 'package:aqualoops_app/screens/customer/cart_screen.dart';
import 'package:aqualoops_app/screens/customer/checkout_screen.dart';
import 'package:aqualoops_app/screens/customer/home_screen.dart';
import 'package:aqualoops_app/screens/customer/my_orders_screen.dart';
import 'package:aqualoops_app/screens/customer/notifications_screen.dart';
import 'package:aqualoops_app/screens/customer/order_success_screen.dart';
import 'package:aqualoops_app/screens/customer/product_details_screen.dart';
import 'package:aqualoops_app/screens/customer/product_screen.dart';
import 'package:aqualoops_app/screens/customer/profile_screen.dart';
import 'package:aqualoops_app/screens/customer/track_order_screen.dart';

import 'load_fonts.dart';

void main() {
  // Measure with real Roboto metrics, not the placeholder square font.
  setUpAll(loadRealFonts);

  setUp(() {
    loggedInUser = null;
    clearCart();
    orders.clear();
    allProducts = [
      Product(
        docId: 'test-1',
        id: 1,
        name: '20L Mineral Water',
        description: 'Pure mineral water for your daily needs.',
        price: 30,
        image: '',
        stock: 100,
        category: '20L',
        rating: 4.8,
      ),
    ];
  });

  // A short screen — roughly what you get with the keyboard open.
  Future<void> pumpSmall(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(360, 480); // width of a small phone
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pumpAndSettle();

    // Flush screen timers (the splash screen's 2s countdown) so none are left
    // pending when the test ends.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  final Map<String, Widget> authScreens = {
    'SplashScreen': const SplashScreen(),
    'LoginScreen': const LoginScreen(),
    'RegisterScreen': const RegisterScreen(),
    'ForgotPasswordScreen': ForgotPasswordScreen(),
    'OtpScreen': const OtpScreen(email: 'user@example.com'),
    'SetNewPasswordScreen': const SetNewPasswordScreen(resetCode: 'abc123'),
  };

  final Map<String, Widget> customerScreens = {
    'HomeScreen': const HomeScreen(),
    'ProductScreen': const ProductScreen(),
    'ProductDetailsScreen': ProductDetailsScreen(
      product: Product(
        id: 1,
        name: '20L Mineral Water',
        description: 'Pure mineral water for your daily needs.',
        price: 30,
        image: '',
        stock: 100,
        category: '20L',
        rating: 4.8,
      ),
    ),
    'CartScreen': const CartScreen(),
    'CheckoutScreen': const CheckoutScreen(),
    'AddressScreen': const AddressScreen(),
    'MyOrdersScreen': const MyOrdersScreen(),
    'TrackOrderScreen': const TrackOrderScreen(),
    'OrderSuccessScreen': const OrderSuccessScreen(),
    'NotificationsScreen': const NotificationsScreen(),
    'ProfileScreen': const ProfileScreen(),
  };

  group('no overflow on a short screen', () {
    authScreens.forEach((name, screen) {
      testWidgets(name, (tester) async {
        await pumpSmall(tester, screen);
        expect(tester.takeException(), isNull, reason: '$name overflowed');
      });
    });

    customerScreens.forEach((name, screen) {
      testWidgets(name, (tester) async {
        await pumpSmall(tester, screen);
        expect(tester.takeException(), isNull, reason: '$name overflowed');
      });
    });

    testWidgets('HomeScreen with items in the cart', (tester) async {
      addToCart(allProducts.first, 2);
      await pumpSmall(tester, const CartScreen());
      expect(tester.takeException(), isNull);
    });

    testWidgets('MyOrdersScreen with an order present', (tester) async {
      orders.insert(
        0,
        Order(
          docId: 'local-test',
          id: '#AQ1001',
          date: DateTime.now(),
          items: [CartOrderItem(product: allProducts.first, quantity: 2)],
          total: 70,
          address: '',
          paymentMethod: 'Cash on Delivery',
        ),
      );
      await pumpSmall(tester, const MyOrdersScreen());
      expect(tester.takeException(), isNull);
    });
  });
}
