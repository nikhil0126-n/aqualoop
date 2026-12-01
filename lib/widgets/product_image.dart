import 'package:flutter/material.dart';

/// Renders a product's Firestore `image` URL, with a water icon fallback.
class ProductImage extends StatelessWidget {
  final String url;
  final IconData fallbackIcon;
  final double iconSize;
  final Color iconColor;

  const ProductImage({
    super.key,
    required this.url,
    this.fallbackIcon = Icons.water_drop,
    this.iconSize = 75,
    this.iconColor = Colors.blue,
  });

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasAbsolutePath || url.trim().isEmpty) {
      return Center(child: Icon(fallbackIcon, size: iconSize, color: iconColor));
    }
    return Image.network(
      url.trim(),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) => Center(
        child: Icon(fallbackIcon, size: iconSize, color: iconColor),
      ),
    );
  }
}
