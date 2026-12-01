import 'package:flutter/material.dart';
import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/screens/admin/add_product_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController searchController = TextEditingController();

  String searchText = '';
  String selectedCategory = 'All';

  /// Filters come from the real catalogue so new categories appear automatically.
  List<String> get categories => ['All', ...productCategories];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    // Products come from Firestore via app_data.allProducts.
    loadProducts().then((_) {
      if (mounted) setState(() => loading = false);
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> confirmDelete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Delete Product?'),
          content: Text('Are you sure you want to delete ${product.name}?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: AppColors.danger),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    try {
      await deleteProduct(product);
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete: $error')),
      );
    }
  }

  void editProduct(Product product) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddProductScreen(product: product),
      ),
    ).then((_) {
      // Return from the edit form with fresh Firestore data.
      if (mounted) setState(() {});
    });
  }

  Widget statusChip(int stock) {
    if (stock == 0) {
      return chip('Out of Stock', AppColors.danger);
    }
    if (stock <= 20) {
      return chip('Low Stock', Colors.orange);
    }
    return chip('In Stock', AppColors.success);
  }

  Widget chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The products that match the selected category and the search text.
    String query = searchText.trim().toLowerCase();
    List<Product> results = [];
    for (int i = 0; i < allProducts.length; i++) {
      Product product = allProducts[i];
      bool matchesCategory =
          selectedCategory == 'All' || product.category == selectedCategory;
      bool matchesSearch =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
      if (matchesCategory && matchesSearch) {
        results.add(product);
      }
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

    // One chip for every category.
    List<Widget> categoryChips = [];
    for (int i = 0; i < categories.length; i++) {
      String category = categories[i];
      categoryChips.add(
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(category),
            selected: selectedCategory == category,
            onSelected: (value) {
              setState(() {
                selectedCategory = category;
              });
            },
            showCheckmark: false,
            backgroundColor: Colors.white,
            selectedColor: AppColors.adminPrimary,
            side: const BorderSide(color: AppColors.adminPrimary),
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selectedCategory == category
                  ? Colors.white
                  : AppColors.adminPrimary,
            ),
          ),
        ),
      );
    }

    // The list of products, or a message when nothing matches.
    Widget productsList;
    if (loading) {
      productsList = const Center(child: CircularProgressIndicator());
    } else if (results.isEmpty) {
      productsList = const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Text(
            'No products found',
            style: TextStyle(color: AppColors.grey),
          ),
        ),
      );
    } else {
      productsList = ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 90),
        itemCount: results.length,
        itemBuilder: (context, index) {
          final product = results[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: cardDecoration(),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.adminPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.water_drop_outlined,
                    color: AppColors.adminPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            product.category,
                            style: const TextStyle(
                              color: AppColors.grey,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 8),
                          statusChip(product.stock),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '₹${product.price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppColors.adminPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      onPressed: () {
                        editProduct(product);
                      },
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.adminPrimary,
                      ),
                      tooltip: 'Edit',
                    ),
                    IconButton(
                      onPressed: () {
                        confirmDelete(product);
                      },
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.danger,
                      ),
                      tooltip: 'Delete',
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    }

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        title: const Text('Products'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.adminPrimary,
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'admin-products-add',
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddProductScreen()),
          ).then((_) {
            if (mounted) setState(() {});
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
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
                hintText: 'Search products...',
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
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
              children: categoryChips,
            ),
          ),
          Expanded(child: productsList),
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
