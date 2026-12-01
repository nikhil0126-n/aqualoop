import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/screens/supplier/order_details.dart';
import 'package:aqualoops_app/utils/app_colors.dart';

class SupplierOrders extends StatefulWidget {
  const SupplierOrders({super.key});

  @override
  State<SupplierOrders> createState() => _SupplierOrdersState();
}

class _SupplierOrdersState extends State<SupplierOrders> {
  final List<String> filters = const [
    'All',
    'New',
    'Accepted',
    'Out for Delivery',
    'Delivered',
  ];

  String selectedFilter = 'All';

  /// Old demo orders used "Pending"; everything new uses the shared
  /// Placed → Accepted → Packed → Out for Delivery → Delivered vocabulary.
  bool matchesFilter(Order order) {
    if (selectedFilter == 'All') return true;
    if (selectedFilter == 'New') {
      return order.status == 'Placed' || order.status == 'Pending';
    }
    return order.status == selectedFilter;
  }

  String itemsSummary(Order order) {
    if (order.items.isEmpty) return 'No items';
    final buffer = StringBuffer();
    for (int i = 0; i < order.items.length && i < 3; i++) {
      if (i > 0) buffer.write(', ');
      buffer.write('${order.items[i].product.name} x ${order.items[i].quantity}');
    }
    if (order.items.length > 3) buffer.write(', +${order.items.length - 3} more');
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final visibleOrders =
        supplierOrders.where((order) => matchesFilter(order)).toList();

    Widget body;
    if (visibleOrders.isEmpty) {
      body = RefreshIndicator(
        onRefresh: loadOrders,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [SizedBox(height: 220, child: emptyOrders())],
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: loadOrders,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          itemCount: visibleOrders.length,
          itemBuilder: (context, index) => orderCard(visibleOrders[index]),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          buildFilters(),
          Expanded(child: body),
        ],
      ),
    );
  }

  Widget buildFilters() {
    List<Widget> chips = [];
    for (final filter in filters) {
      final bool isSelected = selectedFilter == filter;
      chips.add(
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: ChoiceChip(
            label: Text(filter),
            selected: isSelected,
            showCheckmark: false,
            selectedColor: AppColors.supplierPrimary,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : AppColors.grey,
            ),
            onSelected: (_) => setState(() => selectedFilter = filter),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
      scrollDirection: Axis.horizontal,
      child: Row(children: chips),
    );
  }

  Widget orderCard(Order order) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OrderDetails(order: order),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  order.id,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                statusChip(order.status),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              order.customerName.isEmpty ? 'Customer' : order.customerName,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              itemsSummary(order),
              style: const TextStyle(color: AppColors.grey, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.grey,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.address.isEmpty ? 'Address not provided' : order.address,
                    style: const TextStyle(
                      color: AppColors.grey,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '₹${order.total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.supplierDark,
                  ),
                ),
                const Row(
                  children: [
                    Text(
                      'View Details',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.supplierPrimary,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppColors.supplierPrimary,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget statusChip(String status) {
    Color color;
    if (status == 'Delivered') {
      color = AppColors.success;
    } else if (status == 'Out for Delivery') {
      color = AppColors.supplierPrimary;
    } else {
      color = const Color(0xFFF59E0B);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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

  Widget emptyOrders() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 60, color: AppColors.grey),
          SizedBox(height: 14),
          Text(
            'No orders found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.grey,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'New customer orders will appear here.',
            style: TextStyle(color: AppColors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
