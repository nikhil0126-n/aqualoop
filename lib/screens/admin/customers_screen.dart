import 'package:flutter/material.dart';
import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/user.dart';
import 'package:aqualoops_app/services/auth_service.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final TextEditingController searchController = TextEditingController();

  String searchText = '';
  bool loading = true;

  /// Customers from Firestore (`users` where role = customer), enriched with
  /// order counts computed from the `orders` collection.
  List<Map<String, dynamic>> customers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final List<User> users = await AuthService.instance.fetchCustomers();
      await loadOrders();

      final Map<String, Map<String, dynamic>> byUser = {};
      for (final user in users) {
        byUser[user.uid] = {
          'uid': user.uid,
          'name': user.name.isEmpty ? 'Unnamed' : user.name,
          'email': user.email,
          'phone': user.phone.isEmpty ? 'No phone' : user.phone,
          'address': user.address.isEmpty ? 'No address' : user.address,
          'orders': 0,
          'totalSpent': 0,
          'blocked': user.blocked,
        };
      }

      for (final order in orders) {
        if (order.userId.isEmpty) continue;
        final entry = byUser[order.userId];
        if (entry == null) continue;
        entry['orders'] = (entry['orders'] as int) + 1;
        entry['totalSpent'] = (entry['totalSpent'] as num) + order.total;
      }

      if (!mounted) return;
      setState(() {
        customers = byUser.values.toList();
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  /// Block / unblock a customer by writing the flag to their user document.
  Future<void> _toggleBlocked(Map<String, dynamic> customer) async {
    final uid = customer['uid'] as String? ?? '';
    if (uid.isEmpty) return;
    final blocked = !(customer['blocked'] as bool? ?? false);
    try {
      await AuthService.instance.updateProfile(uid, {'blocked': blocked});
      if (!mounted) return;
      setState(() => customer['blocked'] = blocked);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            blocked
                ? '${customer['name']} blocked'
                : '${customer['name']} unblocked',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update: $error')),
      );
    }
  }

  void showCustomerDetails(Map<String, dynamic> customer) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.adminPrimary.withValues(
                        alpha: 0.12,
                      ),
                      child: Text(
                        initialsOf('${customer['name']}'),
                        style: const TextStyle(
                          color: AppColors.adminPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${customer['name']}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${customer['email']}',
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                detailRow(Icons.phone_outlined, '${customer['phone']}'),
                const SizedBox(height: 10),
                detailRow(Icons.location_on_outlined, '${customer['address']}'),
                const SizedBox(height: 10),
                detailRow(
                  Icons.receipt_long_outlined,
                  '${customer['orders']} total orders',
                ),
                const SizedBox(height: 10),
                detailRow(
                  Icons.currency_rupee,
                  '₹${customer['totalSpent']} total spent',
                ),
                const SizedBox(height: 20),
                CustomButton(
                  label: customer['blocked'] == true
                      ? 'UNBLOCK CUSTOMER'
                      : 'BLOCK CUSTOMER',
                  isOutlined: true,
                  color:
                      customer['blocked'] == true ? AppColors.success : AppColors.danger,
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _toggleBlocked(customer);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget detailRow(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.adminPrimary),
        const SizedBox(width: 10),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
      ],
    );
  }

  // The short letters shown inside the round avatar.
  String initialsOf(String name) {
    List<String> parts = name.split(' ');
    String letters = '';
    for (int i = 0; i < parts.length && i < 2; i++) {
      letters = letters + parts[i][0];
    }
    return letters.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    // The customers that match what was typed in the search field.
    String query = searchText.trim().toLowerCase();
    List<Map<String, dynamic>> results;
    if (query.isEmpty) {
      results = customers;
    } else {
      results = [];
      for (int i = 0; i < customers.length; i++) {
        Map<String, dynamic> customer = customers[i];
        String name = customer['name'];
        String email = customer['email'];
        String phone = customer['phone'];
        bool matchesName = name.toLowerCase().contains(query);
        bool matchesEmail = email.toLowerCase().contains(query);
        bool matchesPhone = phone.contains(query);
        if (matchesName || matchesEmail || matchesPhone) {
          results.add(customer);
        }
      }
    }

    String summary = '';
    if (searchText.trim().isEmpty) {
      summary = '${customers.length} customers';
    } else {
      summary = '${results.length} customers found';
    }

    // The small "x" button that clears the search field.
    Widget? clearButton;
    if (searchText.isEmpty) {
      clearButton = null;
    } else {
      clearButton = IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          searchController.clear();
          setState(() {
            searchText = '';
          });
        },
      );
    }

    // The list of customers, or a message when nothing matches.
    Widget customersList;
    if (loading) {
      customersList = const Center(child: CircularProgressIndicator());
    } else if (results.isEmpty) {
      customersList = const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Text(
            'No customers found',
            style: TextStyle(color: AppColors.grey),
          ),
        ),
      );
    } else {
      customersList = ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
        itemCount: results.length,
        itemBuilder: (context, index) {
          final customer = results[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: cardDecoration(),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              onTap: () {
                showCustomerDetails(customer);
              },
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.adminPrimary.withValues(alpha: 0.12),
                child: Text(
                  initialsOf('${customer['name']}'),
                  style: const TextStyle(
                    color: AppColors.adminPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                '${customer['name']}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    '${customer['email']}',
                    style: const TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                  Text(
                    '${customer['phone']}',
                    style: const TextStyle(color: AppColors.grey, fontSize: 12),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.adminPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      customer['blocked'] == true
                          ? 'Blocked · ${customer['orders']} orders'
                          : '${customer['orders']} orders',
                      style: const TextStyle(
                        color: AppColors.adminPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, color: AppColors.grey),
                ],
              ),
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        title: const Text('Customers'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.adminPrimary,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
            child: TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {
                  searchText = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search customers...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.adminPrimary,
                ),
                suffixIcon: clearButton,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
            child: Text(
              summary,
              style: const TextStyle(
                color: AppColors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: customersList),
        ],
      ),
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
