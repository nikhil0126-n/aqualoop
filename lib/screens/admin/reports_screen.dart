import 'package:flutter/material.dart';

import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/order.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const List<String> periodLabels = <String>[
    'Today',
    'This Week',
    'This Month',
    'All Time',
  ];
  static const List<String> dayLabels = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  String selectedPeriod = 'This Week';
  bool isRefreshing = false;

  bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool inPeriod(DateTime date, String period) {
    final now = DateTime.now();
    switch (period) {
      case 'Today':
        return sameDay(date, now);
      case 'This Week':
        final start = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 6));
        return !date.isBefore(start);
      case 'This Month':
        return date.year == now.year && date.month == now.month;
      default:
        return true;
    }
  }

  List<Order> ordersInPeriod() =>
      orders.where((order) => inPeriod(order.date, selectedPeriod)).toList();

  /// Revenue for each of the last seven days, oldest first.
  List<double> dailyRevenue() {
    final now = DateTime.now();
    final amounts = List<double>.filled(7, 0);
    for (final order in orders) {
      for (int i = 0; i < 7; i++) {
        final day = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: 6 - i));
        if (sameDay(order.date, day)) {
          amounts[i] += order.total;
          break;
        }
      }
    }
    return amounts;
  }

  /// Units sold per product, taken from real order items.
  List<Map<String, dynamic>> topProducts(List<Order> source) {
    final totals = <String, int>{};
    final names = <String, String>{};
    for (final order in source) {
      for (final item in order.items) {
        final Product product = item.product;
        final key = product.docId.isNotEmpty ? product.docId : product.name;
        totals[key] = (totals[key] ?? 0) + item.quantity;
        names[key] = product.name;
      }
    }
    final rows = totals.entries
        .map((entry) => <String, dynamic>{
              'name': names[entry.key] ?? entry.key,
              'units': entry.value,
            })
        .toList()
      ..sort((a, b) => (b['units'] as int).compareTo(a['units'] as int));
    if (rows.length > 4) rows.removeRange(4, rows.length);
    final maxUnits = rows.isEmpty ? 1 : (rows.first['units'] as int);
    for (final row in rows) {
      row['share'] = (row['units'] as int) / maxUnits;
    }
    return rows;
  }

  Future<void> refresh() async {
    setState(() => isRefreshing = true);
    await loadOrders();
    if (mounted) setState(() => isRefreshing = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final periodOrders = ordersInPeriod();
    final revenue = periodOrders.fold<double>(
      0,
      (total, order) => total + order.total,
    );
    final customerIds = <String>{};
    for (final order in periodOrders) {
      if (order.userId.isNotEmpty) customerIds.add(order.userId);
    }
    final revenueByDay = dailyRevenue();
    final maxRevenue = revenueByDay.fold<double>(
      0,
      (largest, value) => value > largest ? value : largest,
    );
    final safeMax = maxRevenue <= 0 ? 1.0 : maxRevenue;
    final products = topProducts(periodOrders);

    List<Widget> periodChips = [];
    for (final label in periodLabels) {
      final bool isSelected = selectedPeriod == label;
      periodChips.add(
        ChoiceChip(
          label: Text(label),
          selected: isSelected,
          onSelected: (_) => setState(() => selectedPeriod = label),
          showCheckmark: false,
          backgroundColor: Colors.white,
          selectedColor: AppColors.adminPrimary,
          side: const BorderSide(color: AppColors.adminPrimary),
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selectedPeriod == item['label']
                ? Colors.white
                : AppColors.adminPrimary,
          ),
        ),
      );
    }

    // The bars of the chart.
    List<Widget> barColumns = [];
    for (int i = 0; i < dayLabels.length; i++) {
      barColumns.add(
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 22,
                  height: (bars[i] * 120).roundToDouble(),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.adminPrimary, AppColors.primary],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  dayLabels[i],
                  style: const TextStyle(fontSize: 11, color: AppColors.grey),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // The children of the "Top Products" card.
    List<Widget> productCardChildren = [];
    productCardChildren.add(
      const Text(
        'Top Products',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
    productCardChildren.add(const SizedBox(height: 14));
    for (int i = 0; i < topProducts.length; i++) {
      if (i > 0) {
        productCardChildren.add(const SizedBox(height: 14));
      }
      productCardChildren.add(topProductRow(topProducts[i]));
    }

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        title: const Text('Reports'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.adminPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          // =====================================
          // PERIOD SELECTOR
          // =====================================
          Wrap(spacing: 8, runSpacing: 8, children: periodChips),
          const SizedBox(height: 16),
          // =====================================
          // SUMMARY CARDS
          // =====================================
          Row(
            children: [
              Expanded(
                child: summaryCard(
                  'Revenue',
                  '₹${period['revenue']}',
                  Icons.currency_rupee,
                  AppColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: summaryCard(
                  'Orders',
                  '${period['orders']}',
                  Icons.shopping_bag_outlined,
                  AppColors.adminPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: summaryCard(
                  'New Customers',
                  '${period['newCustomers']}',
                  Icons.people_outline,
                  Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // =====================================
          // BAR CHART (Row + Column, no package)
          // =====================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            decoration: cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Orders per Day',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Weekly sales trend (Mon - Sun)',
                  style: TextStyle(color: AppColors.grey, fontSize: 12),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 170,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: barColumns,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // =====================================
          // TOP PRODUCTS
          // =====================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: productCardChildren,
            ),
          ),
          const SizedBox(height: 22),
          CustomButton(
            label: 'Export Report',
            icon: Icons.download_outlined,
            color: AppColors.adminPrimary,
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$selectedPeriod report exported (demo)'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // One summary card of the top row.
  Widget summaryCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.adminPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  // One row of the "Top Products" card.
  Widget topProductRow(Map<String, dynamic> product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${product['name']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '${product['units']} units',
              style: const TextStyle(color: AppColors.grey, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: product['share'],
            minHeight: 6,
            backgroundColor: AppColors.lightGrey,
            color: AppColors.adminPrimary,
          ),
        ),
      ],
    );
  }

  BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}
