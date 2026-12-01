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
