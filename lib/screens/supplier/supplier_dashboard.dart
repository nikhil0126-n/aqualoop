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
              buildHeader(),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: statCard(
                      "Today's Deliveries",
                      '${todaysOrders.length}',
                      Icons.local_shipping,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: statCard('Pending', '$pending', Icons.pending_actions),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: statCard(
                      "Today's Earnings",
                      '₹${sumEarnings(todaysOrders).toStringAsFixed(0)}',
                      Icons.currency_rupee,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Today's Route",
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    stops.isEmpty ? 'No stops' : '$completed of ${stops.length} stops',
                    style: const TextStyle(color: AppColors.grey, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (stops.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'New customer orders will show up on your route here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.grey, fontSize: 13),
                  ),
                )
              else
                for (int i = 0; i < stops.length; i++)
                  buildStopCard(stops[i], i + 1),
              const SizedBox(height: 8),
              buildTipCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildHeader() {
    final supplier = currentSupplierProfile;
    final name = loggedInUser?.name.isNotEmpty == true
        ? loggedInUser!.name
        : (supplier?.name ?? 'Supplier');
    final route = supplier?.route.isNotEmpty == true
        ? supplier!.route
        : 'Your delivery route';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.supplierPrimary, AppColors.supplierDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white,
            child: Icon(
              Icons.local_shipping,
              color: AppColors.supplierDark,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  route,
                  style: const TextStyle(color: Colors.white, fontSize: 12.5),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: signOut,
            icon: const Icon(Icons.logout, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Future<void> signOut() async {
    await AuthService.instance.signOut();
    loggedInUser = null;
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const SupplierLogin()),
      (route) => false,
    );
  }

  Widget buildStopCard(Order order, int number) {
    final bool isCurrent = !order.isDelivered;
    final status = order.isDelivered
        ? 'Delivered'
        : order.status == 'Out for Delivery'
        ? 'In Route'
        : 'Pending';

    List<Widget> infoChildren = [
      Text(
        order.customerName.isEmpty ? 'Customer' : order.customerName,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      Text(
        order.address.isEmpty ? 'Address not provided' : order.address,
        style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          const Icon(Icons.receipt_outlined, size: 14, color: AppColors.grey),
          const SizedBox(width: 4),
          Text(
            order.id,
            style: const TextStyle(color: AppColors.grey, fontSize: 12.5),
          ),
          const SizedBox(width: 10),
          statusChip(status),
        ],
      ),
    ];
    if (isCurrent) {
      infoChildren.add(const SizedBox(height: 12));
      infoChildren.add(
        CustomButton(
          label: 'Navigate',
          isOutlined: true,
          icon: Icons.navigation_outlined,
          onPressed: () => navigateTo(order),
        ),
      );
    }

    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OrderDetails(order: order),
          ),
        );
        if (mounted) setState(() {});
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCurrent
                    ? AppColors.supplierPrimary
                    : AppColors.supplierLight,
              ),
              child: Text(
                '$number',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isCurrent ? Colors.white : AppColors.supplierDark,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: infoChildren,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTipCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.supplierLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline, color: AppColors.supplierPrimary),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivery Tip',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  'Group nearby stops together to finish your route faster and save fuel.',
                  style: TextStyle(
                    color: AppColors.grey,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.supplierPrimary),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.supplierDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 11,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget statusChip(String status) {
    Color color;
    if (status == 'Delivered') {
      color = AppColors.success;
    } else if (status == 'In Route') {
      color = AppColors.supplierPrimary;
    } else {
      color = const Color(0xFFF59E0B);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
