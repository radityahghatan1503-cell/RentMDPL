import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class ProductImage extends StatelessWidget {
  final String? imageUrl;
  final Widget placeholder;
  const ProductImage({super.key, required this.imageUrl, required this.placeholder});

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    if (url == null || url.isEmpty) return placeholder;
    if (url.startsWith('https://') || url.startsWith('http://')) {
      return Image.network(url, fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => placeholder);
    }
    if (kIsWeb) return placeholder;
    return Image.file(File(url), fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder);
  }
}
