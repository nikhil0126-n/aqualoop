import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/screens/supplier/delivery_screen.dart';
import 'package:aqualoops_app/screens/supplier/earnings_screen.dart';
import 'package:aqualoops_app/screens/supplier/order_details.dart';
import 'package:aqualoops_app/screens/supplier/supplier_login.dart';
import 'package:aqualoops_app/screens/supplier/supplier_orders.dart';
import 'package:aqualoops_app/services/auth_service.dart';
import 'package:aqualoops_app/services/launch_helpers.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/bottom_navbar.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';

class SupplierDashboard extends StatefulWidget {
  const SupplierDashboard({super.key});

  @override
  State<SupplierDashboard> createState() => _SupplierDashboardState();
}

class _SupplierDashboardState extends State<SupplierDashboard> {
  int selectedIndex = 0;

  /// Stops are derived from Firestore orders, not bundled demo data.
  List<Order> get routeOrders {
    final all = supplierOrders;
    // Delivered orders first, then active ones, each group newest first.
    final delivered = all.where((o) => o.isDelivered).toList();
    final active = all.where((o) => !o.isDelivered).toList();
    return [...delivered, ...active];
  }

  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> navigateTo(Order order) async {
    if (order.address.isEmpty) {
      _toast('No address saved for ${order.id}');
      return;
    }
    final opened = await LaunchHelpers.maps(order.address);
    if (!opened) _toast('Could not open a map app');
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps the state of every tab alive.
      body: IndexedStack(
        index: selectedIndex,
        children: [
          buildHome(),
          const SupplierOrders(),
          const DeliveryScreen(),
          const EarningsScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: selectedIndex,
        selectedColor: AppColors.supplierPrimary,
        onTap: (index) => setState(() => selectedIndex = index),
        items: const [
          BottomNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home,
            label: 'Dashboard',
          ),
          BottomNavItem(
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long,
            label: 'Orders',
          ),
          BottomNavItem(
            icon: Icons.navigation_outlined,
            activeIcon: Icons.navigation,
            label: 'Delivery',
          ),
          BottomNavItem(
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet,
            label: 'Earnings',
          ),
        ],
      ),
    );
  }

  // =====================================================
  // DASHBOARD HOME TAB
  // =====================================================

  Widget buildHome() {
    final stops = routeOrders;
    final now = DateTime.now();
    final todaysOrders = stops.where((o) => sameDay(o.date, now)).toList();
    final completed = todaysOrders.where((o) => o.isDelivered).length;
    final pending = todaysOrders
        .where((o) => !o.isDelivered && o.status != 'Out for Delivery')
        .length;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [