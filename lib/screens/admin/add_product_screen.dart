import 'package:flutter/material.dart';
import 'package:aqualoops_app/data/app_data.dart';
import 'package:aqualoops_app/models/product.dart';
import 'package:aqualoops_app/utils/app_colors.dart';
import 'package:aqualoops_app/widgets/custom_button.dart';
import 'package:aqualoops_app/widgets/custom_textfield.dart';

class AddProductScreen extends StatefulWidget {
  /// Pass an existing product to edit it, leave null to add a new one.
  final Product? product;

  const AddProductScreen({super.key, this.product});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController stockController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController imageUrlController = TextEditingController();

  /// Existing categories plus the common defaults for new products.
  List<String> get categories => categoryOptions;

  String? selectedCategory;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product == null) return;
    // Prefill the form when editing an existing product.
    nameController.text = product.name;
    priceController.text = product.price.toStringAsFixed(0);
    stockController.text = product.stock.toString();
    descriptionController.text = product.description;
    imageUrlController.text = product.image;
    if (categories.contains(product.category)) {
      selectedCategory = product.category;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    stockController.dispose();
    descriptionController.dispose();
    imageUrlController.dispose();
    super.dispose();
  }

  /// Stores an image URL on the product; the URL is saved with the product.
  Future<void> editImageUrl() async {
    final urlController = TextEditingController(text: imageUrlController.text);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Product Image'),
        content: TextField(
          controller: urlController,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Image URL',
            hintText: 'https://...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != true) return;
    setState(() => imageUrlController.text = urlController.text.trim());
  }

  Future<void> saveProduct() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final existing = widget.product;
    final product = Product(
      docId: existing?.docId ?? '',
      id: existing?.id ?? nextProductId(),
      name: nameController.text.trim(),
      description: descriptionController.text.trim(),
      price: double.parse(priceController.text.trim()),
      image: imageUrlController.text.trim(),
      stock: int.parse(stockController.text.trim()),
      category: selectedCategory ?? '',
      rating: existing?.rating ?? 0,
    );

    try {
      if (existing == null || existing.docId.isEmpty) {
        await addProduct(product);
      } else {
        await updateProduct(product);
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Product added successfully'
                : 'Product updated successfully',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save product: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // One dropdown entry for every category.
    List<DropdownMenuItem<String>> categoryItems = [];
    for (int i = 0; i < categories.length; i++) {
      String category = categories[i];
      categoryItems.add(
        DropdownMenuItem(value: category, child: Text(category)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.adminBackground,
      appBar: AppBar(
        title: Text(widget.product == null ? 'Add Product' : 'Edit Product'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.adminPrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: editImageUrl,
                child: Container(
                  width: double.infinity,
                  height: 150,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.adminPrimary.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  child: imageUrlController.text.trim().isEmpty
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo,
                              color: AppColors.adminPrimary,
                              size: 36,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Add Product Image URL',
                              style: TextStyle(
                                color: AppColors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        )
                      : Image.network(
                          imageUrlController.text.trim(),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.grey,
                              size: 40,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 22),
              CustomTextField(
                controller: nameController,
                label: 'Product Name',
                hint: 'e.g. 20L Mineral Water',
                prefixIcon: Icons.label_outline,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Product name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: priceController,
                      label: 'Price',
                      hint: '30',
                      prefixIcon: Icons.currency_rupee,
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Price is required';
                        }
                        if (double.tryParse(value.trim()) == null) {
                          return 'Enter a valid price';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: CustomTextField(
                      controller: stockController,
                      label: 'Stock',
                      hint: '100',
                      prefixIcon: Icons.inventory_2_outlined,
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Stock is required';
                        }
                        if (int.tryParse(value.trim()) == null) {
                          return 'Enter a valid number';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                  border: OutlineInputBorder(),
                ),
                items: categoryItems,
                onChanged: (value) {
                  setState(() {
                    selectedCategory = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a category';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: descriptionController,
                label: 'Description',
                hint: 'Short description of the product',
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Description is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 26),
              CustomButton(
                label: widget.product == null
                    ? 'SAVE PRODUCT'
                    : 'UPDATE PRODUCT',
                color: AppColors.adminPrimary,
                isLoading: _saving,
                onPressed: saveProduct,
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}
