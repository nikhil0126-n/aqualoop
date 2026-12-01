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

